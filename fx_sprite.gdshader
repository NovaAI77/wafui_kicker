shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Every flat effect particle, drawn by hand so it stays sharp at any size: smoke, flame, drop, bubble, glint, star, spark.
uniform int shape = 0;
uniform float bright = 1.0;
uniform bool along = false;       // point the sprite the way it is flying (drops and sparks)
uniform float stretch = 1.0;
varying flat float seed;
varying flat float age;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.6 + vn(p * 2.2 + 5.0) * 0.4; }
void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.61803);
	age = INSTANCE_CUSTOM.y;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec2 v = VERTEX.xy;
	if (along) {
		vec3 dir = MODEL_MATRIX[1].xyz / max(length(MODEL_MATRIX[1].xyz), 0.0001);
		vec3 see = normalize(INV_VIEW_MATRIX[3].xyz - c);
		vec3 x = cross(dir, see);
		if (length(x) > 0.05) { up = dir; right = normalize(x); v.y *= stretch; }
	} else {
		float a = INSTANCE_CUSTOM.x;
		v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v;
	}
	VERTEX = c + (right * v.x + up * v.y) * s;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float d = length(p);
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float a = 0.0;
	if (shape == 0) {
		// rounded cartoon smoke, lit from above, that breaks up as it ages
		float n = fbm(p * 1.7 + seed * 40.0 + vec2(0.0, -age));
		float b = 1.0 - d + (n - 0.5) * 0.75 - age * 0.35;
		a = smoothstep(0.08, 0.3, b);
		c *= 0.78 + 0.34 * smoothstep(-0.5, 0.6, p.y + (n - 0.5) * 0.9);
	} else if (shape == 1) {
		float n = fbm(p * vec2(1.9, 1.3) + vec2(seed * 40.0, -age * 2.6));
		float b = 1.0 - length(p * vec2(1.2, 0.9)) + (n - 0.5) * 1.15 - age * 0.55;
		a = smoothstep(0.08, 0.3, b);
		c = mix(c * 0.7, c, smoothstep(0.2, 0.3, b));
		// bright hearts only while it is young and only in some, so a crowd of them reads as one fire
		c = mix(c, vec3(1.0, 0.36, 0.02) * 1.7, smoothstep(0.42, 0.62, b) * (1.0 - smoothstep(0.3, 0.8, age)));
		c = mix(c, vec3(1.0, 0.8, 0.36) * 2.2, smoothstep(0.7, 0.98, b) * (1.0 - smoothstep(0.2, 0.6, age)));
		a *= 1.0 - smoothstep(0.7, 1.0, age);
	} else if (shape == 2) {
		// drop: round nose, thin tail
		vec2 q = vec2(p.x * (1.0 + 0.9 * smoothstep(0.1, -1.0, p.y)), p.y);
		float b = length(q);
		a = smoothstep(0.86, 0.76, b);
		c = mix(c, c * 0.55, smoothstep(0.5, 0.72, b));
		c = mix(c, vec3(1.0), smoothstep(0.24, 0.16, length(p - vec2(-0.22, 0.3))) * 0.9);
	} else if (shape == 3) {
		float rim = smoothstep(0.62, 0.86, d) * smoothstep(0.95, 0.88, d);
		float pop = smoothstep(0.9, 0.97, age);
		vec3 film = 0.6 + 0.4 * cos(vec3(0.0, 2.1, 4.2) + p.x * 2.4 + p.y * 3.1 + seed * 6.0 + TIME);
		c = mix(c, film, 0.32);
		a = max(rim * 0.85, smoothstep(0.92, 0.86, d) * 0.14);
		float shine = smoothstep(0.2, 0.12, length((p - vec2(-0.4, 0.42)) * vec2(1.0, 1.4))) + smoothstep(0.1, 0.05, length(p - vec2(0.42, -0.42))) * 0.7;
		a = max(a, shine);
		c = mix(c, vec3(1.3), clamp(shine, 0.0, 1.0));
		float spokes = smoothstep(0.75, 0.9, cos(atan(p.y, p.x) * 8.0)) * smoothstep(0.55, 0.65, d) * smoothstep(1.0, 0.9, d);
		a = mix(a, spokes, pop);
	} else if (shape == 4) {
		// four-pointed glint: swells once and fades once, no flicker
		vec2 q = abs(p);
		float g = 0.055 / (q.x * q.y * 11.0 + 0.045 + d * d * 0.55) - 0.09;
		a = clamp(g, 0.0, 1.0) * smoothstep(1.0, 0.7, d) * sin(clamp(age, 0.0, 1.0) * PI);
		c = mix(c, vec3(1.6), smoothstep(0.35, 0.1, d));
	} else if (shape == 5) {
		float an = atan(p.x, p.y);
		float seg = TAU / 5.0;
		float w = abs(mod(an + seg * 0.5, seg) - seg * 0.5);
		vec2 q = vec2(cos(w), sin(w)) * d;
		// edge from the tip (0.95, 0) to the inner corner
		vec2 tip = vec2(0.95, 0.0); vec2 inn = vec2(cos(seg * 0.5), sin(seg * 0.5)) * 0.44;
		vec2 e = inn - tip; float side = (q.x - tip.x) * e.y - (q.y - tip.y) * e.x;
		float b = -side / length(e);
		a = smoothstep(-0.03, 0.03, b);
		c = mix(c * 0.6, c * 1.25, smoothstep(0.08, 0.14, b));
	} else {
		float b = 1.0 - length(vec2(p.x * 2.6, p.y));
		a = smoothstep(0.0, 0.5, b);
		c = mix(c, vec3(1.5), smoothstep(0.4, 0.8, b));
	}
	ALBEDO = c * bright;
	ALPHA = clamp(a * COLOR.a, 0.0, 1.0);
}
