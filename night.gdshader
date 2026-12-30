shader_type spatial;
// City at night through a penthouse window: haze, moon, two rows of towers with lit windows.
render_mode unshaded;
uniform float aspect = 4.3;
uniform float energy = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float tower(float x, float n, float seed) { return hash(vec2(floor(x * n), seed)); }
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	vec3 c = mix(vec3(0.42, 0.08, 0.3), vec3(0.03, 0.015, 0.09), smoothstep(0.1, 0.85, u.y));
	vec2 p = vec2(u.x * aspect, u.y);
	vec2 sg = p * 26.0;
	float st = hash(floor(sg));
	c += vec3(0.9, 0.85, 1.0) * step(0.965, st) * smoothstep(0.16, 0.0, length(fract(sg) - 0.5)) * smoothstep(0.45, 0.8, u.y) * (0.6 + 0.4 * sin(st * 400.0));
	float moon = length(p - vec2(aspect * 0.5, 0.7));
	c = mix(c, vec3(1.0, 0.86, 0.72), smoothstep(0.155, 0.148, moon));
	c += vec3(0.5, 0.2, 0.32) * exp(-moon * 5.0) * 0.6;
	for (int i = 0; i < 2; i++) {
		float n = i == 0 ? 9.0 : 6.0;
		float x = p.x + float(i) * 0.37;
		float h = (i == 0 ? 0.3 : 0.12) + tower(x, n, 3.0 + float(i)) * (i == 0 ? 0.36 : 0.34);
		float body = step(u.y, h);
		vec3 bc = i == 0 ? vec3(0.13, 0.04, 0.17) : vec3(0.045, 0.015, 0.07);
		vec2 w = vec2(fract(x * n) * 7.0, u.y * 30.0);
		float lit = step(0.62, hash(floor(vec2(x * n * 7.0, u.y * 30.0)) + float(i) * 9.0));
		float win = step(0.25, fract(w.x)) * step(fract(w.x), 0.75) * step(0.3, fract(w.y)) * step(fract(w.y), 0.8) * step(0.5, w.x) * step(w.x, 6.5);
		vec3 wc = mix(vec3(1.0, 0.72, 0.3), vec3(1.0, 0.3, 0.65), step(0.75, hash(floor(vec2(x * n * 7.0, u.y * 30.0)) + 5.0)));
		bc = mix(bc, wc * (i == 0 ? 0.55 : 0.9), lit * win);
		c = mix(c, bc, body);
	}
	ALBEDO = c * energy;
}
