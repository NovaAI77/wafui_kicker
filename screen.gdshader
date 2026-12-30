shader_type spatial;
// Little animated arcade screen: scrolling pitch lines, a bouncing ball and colour bars.
render_mode unshaded;
uniform float seed = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.3, 0.7);
void fragment() {
	vec2 u = UV;
	float t = seed * 3.7;
	vec3 c = mix(vec3(0.05, 0.02, 0.2), tint * 0.45, u.y);
	float d = 0.12 / max(u.y - 0.42, 0.02);
	float g = step(0.5, fract(d * 2.0 + t * 2.0)) * step(0.45, u.y);
	c = mix(c, vec3(0.1, 0.55, 0.25) * (0.7 + 0.5 * g), step(0.45, u.y));
	vec2 b = vec2(0.5 + 0.33 * sin(t * 1.7), 0.66 - 0.4 * abs(sin(t * 2.6)));
	c = mix(c, vec3(1.0), 1.0 - smoothstep(0.07, 0.085, length((u - b) * vec2(1.0, 0.8))));
	c = mix(c, tint, step(u.y, 0.12) * step(0.4, fract(u.x * 6.0 - t)));
	ALBEDO = c * (0.88 + 0.12 * sin(u.y * 220.0)) * 1.15;
}
