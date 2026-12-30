shader_type spatial;
// Anime cel shading for characters. Shadows take a deeper, warmer version of the colour they fall on (never gray),
// lights are clamped so neon can't blow her out, the face stays clean, and the hair carries a soft ring of light.
render_mode cull_disabled, depth_draw_opaque, ambient_light_disabled;   // double sided: hair cards and open seams would show as holes otherwise

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap, repeat_disable;   // red = face, green = hair, blue = skin
uniform float fill = 0.6;                 // self-lit floor so she never goes muddy
uniform float vivid = 1.0;
uniform sampler2D glow_tex : hint_default_black, filter_linear_mipmap, repeat_disable;   // optional: trim that lights up (see led_face.gd)
uniform vec3 glow_col : source_color = vec3(0.1, 0.5, 1.0);
uniform float glow_amt = 0.0;
uniform float glow_swap = 0.0;
uniform vec3 glow_key : source_color = vec3(0.0);   // or: everything painted in this colour lights up

uniform vec3 skin_from : source_color = vec3(0.0);   // the skin colour on the model, and the one picked in MAKE A FACE
uniform vec3 skin_to : source_color = vec3(0.0);

vec3 reskin(vec3 c) {
	float k = max(skin_from.r, max(skin_from.g, skin_from.b));
	float hi = max(c.r, max(c.g, c.b));
	if (k <= 0.0) { return c; }
	float same = smoothstep(0.27, 0.15, distance(c / max(hi, 0.001), skin_from / k)) * smoothstep(0.1, 0.3, hi / k);
	return mix(c, skin_to * (c / max(skin_from, vec3(0.02))), same);
}

float trim_of(vec2 at, vec3 paint) {
	float hi = max(paint.r, max(paint.g, paint.b));
	float k = max(glow_key.r, max(glow_key.g, glow_key.b));
	float same = k > 0.0 ? smoothstep(0.42, 0.2, distance(paint / max(hi, 0.001), glow_key / k)) * smoothstep(0.015, 0.06, hi) : 0.0;
	return max(texture(glow_tex, at).r, same * 0.4);
}
uniform vec3 rim_color : source_color = vec3(0.86, 0.9, 1.0);
uniform float rim_power = 3.2;
uniform float rim_strength = 0.4;

varying vec3 world_n;

void vertex() { world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

vec3 shade_of(vec3 c) {
	// what a colour turns into in shadow: skin goes rosy, yellow goes amber, white goes soft lilac
	float hi = max(c.r, max(c.g, c.b));
	float sat = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001);
	vec3 warm = mix(vec3(0.88, 0.66, 0.68), vec3(0.6, 0.5, 0.6), smoothstep(0.6, 0.9, sat));
	return pow(c, vec3(1.15)) * mix(vec3(0.68, 0.64, 0.86), warm, smoothstep(0.06, 0.3, sat));
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 m = texture(mask_tex, UV).rgb;
	vec3 base = texture(albedo_tex, UV).rgb;
	base = reskin(base);
	float trim = trim_of(UV, base);
	{ // those parts take on the colour of the mood
		float on = smoothstep(0.012, 0.045, trim) * glow_swap;
		base = mix(base, glow_col * max(base.r, max(base.g, base.b)), on);
	}
	base = max(mix(vec3(dot(base, vec3(0.299, 0.587, 0.114))), base, vivid + 0.2 * m.b + 0.08 * m.g), vec3(0.0)) * (1.0 + 0.16 * m.g + 0.14 * m.b);
	ALBEDO = base;
	ROUGHNESS = 0.75;
	SPECULAR = 0.15;
	METALLIC = m.r * 0.5;                       // carries the face mask into light(); not used as metal
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim = smoothstep(0.35, 0.75, fres) * rim_strength * (1.0 - 0.7 * m.r);
	// a key light that travels with the camera, high on the left, gives volume from every side
	float form = smoothstep(-0.02, 0.26, dot(NORMAL, normalize(vec3(-0.5, 0.62, 0.6))));
	form = mix(form, max(form, 0.96), m.r);
	vec3 lit = mix(shade_of(base), base * 1.16, form);
	// the ring of light round the crown and down the pigtails
	float ring = NORMAL.y + 0.05 * sin(NORMAL.x * 21.0) + 0.03 * sin(NORMAL.x * 47.0 + 1.0);
	ring = smoothstep(0.52, 0.57, ring) * (1.0 - smoothstep(0.66, 0.71, ring)) * smoothstep(0.35, 0.6, NORMAL.z);
	lit += vec3(0.2, 0.18, 0.12) * ring * m.g;
	EMISSION = lit * fill + rim_color * rim * (0.2 + base * 0.6) + glow_col * trim * glow_amt;
}

void light() {
	float face = METALLIC * 2.0;
	float ndl = dot(NORMAL, LIGHT);
	float ramp = mix(smoothstep(0.0, 0.16, ndl), 0.8, face);
	float att = mix(ATTENUATION, max(ATTENUATION, 0.85), face * float(LIGHT_IS_DIRECTIONAL));
	float lum = dot(LIGHT_COLOR, vec3(0.299, 0.587, 0.114));
	vec3 lc = mix(vec3(lum), LIGHT_COLOR, 0.3);
	DIFFUSE_LIGHT += min(lc * att, vec3(1.0)) * 0.24 * ramp / (1.0 - METALLIC);
}
