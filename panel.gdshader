shader_type spatial;
// Glossy arcade laminate: big satin panels with thin bright seams, and an optional scatter of neon stars and rings.
render_mode diffuse_toon, specular_toon, cull_disabled;
uniform vec3 base : source_color = vec3(0.3, 0.1, 0.5);
uniform vec3 pop_a : source_color = vec3(1.0, 0.3, 0.6);
uniform vec3 pop_b : source_color = vec3(0.3, 0.8, 1.0);
uniform float panel = 0.6;
uniform float pattern = 0.0;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float k = abs(fract(a / 6.28318 * 5.0) - 0.5) * 2.0;
	return length(p) - r * mix(0.45, 1.0, pow(1.0 - k, 1.6));
}
void fragment() {
	vec3 an = abs(ln);
	vec2 uv = an.x > max(an.y, an.z) ? lp.zy : (an.y > an.z ? lp.xz : lp.xy);
	vec2 f = abs(fract(uv / panel) - 0.5) * panel;
	float px = fwidth(uv.x) + fwidth(uv.y) + 0.0005;
	float seam = 1.0 - smoothstep(0.003, 0.003 + px, panel * 0.5 - max(f.x, f.y));
	vec3 c = base * mix(1.0, 0.72, seam);
	vec3 glow = vec3(0.0);
	if (pattern > 0.5) {
		vec2 g = uv / 0.42;
		vec2 id = floor(g);
		vec2 q = (fract(g) - 0.5) * 0.42 - (vec2(h1(id), h1(id + 7.3)) - 0.5) * 0.16;
		float t = h1(id + 3.7) * 6.28;
		q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q;
		float pick = h1(id + 11.1);
		float d = pick < 0.45 ? abs(star(q, 0.075)) - 0.004 : (pick < 0.75 ? abs(length(q) - 0.05) - 0.005 : abs(q.y - 0.018 * sin(q.x * 60.0)) + step(0.085, abs(q.x)) - 0.006);
		float m = 1.0 - smoothstep(0.0, px, d);
		glow = mix(pop_a, pop_b, step(0.5, h1(id + 5.5))) * m;
		c = mix(c, glow, m * 0.55);
	}
	ALBEDO = c;
	EMISSION = glow * 0.35;
	ROUGHNESS = 0.42;
	SPECULAR = 0.35;
}
