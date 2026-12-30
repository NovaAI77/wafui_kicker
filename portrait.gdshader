shader_type spatial;
// Locker-room figures, built-in or from a pack. Works from the model's own texture: skin lets light in, cloth gets a weave
// and a soft edge, painted detail (stitches, hair, wrinkles) gets real depth.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, sss_mode_skin;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gloss_tex : hint_default_black, filter_linear_mipmap, repeat_disable;   // optional: where it is wet (eyes)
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
uniform vec4 rough_ch = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 metal_ch = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough_mul = 1.0;
uniform float metal_mul = 0.0;
uniform float has_normal = 0.0;
uniform float real = 0.0;              // 1 = a detailed, lifelike model: gentler skin light, no depth carved from its photos
uniform float relief = 1.0;            // depth taken from the painting
uniform float per_metre = 1.0;         // model units in one metre of figure
varying vec3 rest;
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
void vertex() { rest = VERTEX * per_metre; }
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 base = texture(albedo_tex, UV).rgb * tint.rgb;
	base = reskin(base);
	// what is it? warm mid-tones are skin; blond hair and leather count a little, which suits them
	float mx = max(base.r, max(base.g, base.b)); float mn = min(base.r, min(base.g, base.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float hue = (base.g - base.b) / max(mx - mn, 0.001);          // 0 = red, 1 = yellow, only meaningful while red is strongest
	float warm = step(base.g, base.r) * step(base.b, base.g + 0.03) * smoothstep(0.1, 0.22, sat) * smoothstep(0.95, 0.72, sat);
	float skin = warm * smoothstep(0.8, 0.5, hue) * smoothstep(0.16, 0.36, mx);
	float metal = dot(texture(metal_tex, UV), metal_ch) * metal_mul;
	float gloss = texture(gloss_tex, UV).r;
	float cloth = (1.0 - skin) * (1.0 - smoothstep(0.1, 0.5, metal)) * (1.0 - gloss);
	// the painting's own light and dark, read as height
	vec2 px = fwidth(UV);
	vec2 e = max(px, vec2(0.6) / vec2(textureSize(albedo_tex, 0)));
	float hx = lum(texture(albedo_tex, UV + vec2(e.x, 0.0)).rgb) - lum(texture(albedo_tex, UV - vec2(e.x, 0.0)).rgb);
	float hy = lum(texture(albedo_tex, UV + vec2(0.0, e.y)).rgb) - lum(texture(albedo_tex, UV - vec2(0.0, e.y)).rgb);
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX); vec2 dux = dFdx(UV); vec2 duy = dFdy(UV);
	vec3 p2 = cross(dpy, n); vec3 p1 = cross(n, dpx);
	vec3 T = p2 * dux.x + p1 * duy.x; vec3 B = p2 * dux.y + p1 * duy.y;
	float inv = 1.0 / sqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= inv; B *= inv;
	vec3 nn = n;
	if (has_normal > 0.5) {
		vec3 t = texture(normal_tex, UV).xyz * 2.0 - 1.0;
		t.z = sqrt(max(1.0 - dot(t.xy, t.xy), 0.0));
		nn = normalize(T * t.x + B * t.y + n * t.z);
	}
	vec2 hh = clamp(vec2(hx, hy) * relief * mix(1.5, 0.8, skin), -0.45, 0.45);
	nn = normalize(nn - (T * hh.x + B * hh.y) * (1.0 - gloss));
	// fine grain that no texture has room for: pores on skin, a twill weave on cloth. Fades out before it can shimmer
	float mm = length(fwidth(rest)) * 1000.0;
	float close = smoothstep(1.6, 0.35, mm);
	vec3 r = rest * 1000.0;
	float pore = vn(r * 0.75) - 0.5;
	float weave = sin((r.x + r.y + r.z * 0.6) * 3.6) * 0.5 + sin((r.x - r.y * 0.9 - r.z) * 3.6) * 0.3;
	float micro = mix(weave * cloth * 0.5, pore * 0.8, skin) * close * (1.0 - gloss);
	nn = normalize(nn + (vec3(dFdx(micro), dFdy(micro), 0.0)) * -0.22);
	NORMAL = nn;
	float mottling = vn(r * 0.035) - 0.5;
	vec3 c = base * (1.0 + micro * 0.1);
	c = mix(c, c * vec3(1.02, 0.97, 0.96), skin * clamp(mottling * 1.6 + 0.3, 0.0, 1.0));
	c = mix(c, c * mix(0.12, 0.86, smoothstep(0.25, 0.7, mx)), gloss);   // wet eyes: black pupils, whites that are not paper
	c /= 1.0 + mix(0.55, 0.62, real) * smoothstep(0.35, 1.0, lum(c));   // pale skin and white shirts keep their shading under the lamps
	ALBEDO = c;
	float rough = clamp(dot(texture(rough_tex, UV), rough_ch) * rough_mul, 0.0, 1.0);
	rough = mix(clamp(rough, 0.5, 1.0), clamp(rough * 0.72, 0.36, 0.62) + pore * 0.08 * close, skin);
	rough = mix(rough, max(rough, mix(0.8, 0.62, skin)), real);
	ROUGHNESS = mix(mix(rough, 0.24, clamp(metal, 0.0, 1.0)), 0.17, gloss);
	METALLIC = clamp(metal, 0.0, 1.0) * (1.0 - gloss);
	SPECULAR = mix(mix(0.3, 0.5, skin), 0.38, gloss);
	SPECULAR *= mix(1.0, 0.62, real);
	SSS_STRENGTH = skin * mix(0.32, 0.13, real);
	BACKLIGHT = vec3(0.42, 0.09, 0.05) * skin * mix(1.0, 0.3, real);
	RIM = cloth * 0.32;
	RIM_TINT = 0.7;
	float dent = clamp((lum(textureLod(albedo_tex, UV, 3.0).rgb) - lum(base)) * 1.6, 0.0, 0.5);
	AO = 1.0 - dent * (1.0 - gloss);
	AO_LIGHT_AFFECT = 0.35;
	float trim = trim_of(UV, base);
	{ // those parts take on the colour of the mood
		float on = smoothstep(0.012, 0.045, trim) * glow_swap;
		ALBEDO = mix(ALBEDO, glow_col * max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)), on);
	}
	EMISSION += glow_col * trim * glow_amt;
}
