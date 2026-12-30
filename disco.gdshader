shader_type spatial;
// Mirror ball: square facets that flash as it turns.
render_mode unshaded;
varying vec3 vn;
void vertex() { vn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec2 g = UV * vec2(36.0, 18.0);
	vec2 id = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	float h = hash(id);
	float flash = pow(h, 9.0) * 0.6;
	vec3 c = mix(vec3(0.22, 0.14, 0.42), vec3(0.75, 0.7, 0.95), 0.5 + 0.5 * vn.y * 0.6 + h * 0.25);
	c = mix(c, h < 0.5 ? vec3(1.0, 0.45, 0.8) : vec3(0.4, 0.9, 1.0), 0.35);
	c += vec3(1.5) * flash;
	ALBEDO = mix(c, vec3(0.1, 0.05, 0.2), step(0.44, max(f.x, f.y)));
}
