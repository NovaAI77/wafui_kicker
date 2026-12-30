shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The tail behind a special ball. UV.x = 1 at the ball, 0 at the end; UV.y across; UV2.x = metres along the ground.
uniform vec3 core : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 edge : source_color = vec3(0.9, 0.2, 0.03);
uniform float rough = 0.7;      // how ragged
uniform float crisp = 1.0;      // cut-out cartoon edge, or soft mist
uniform float flow = 5.0;       // how fast it streams backwards
uniform float grain = 4.0;
uniform float sparkle = 0.0;
uniform float hot = 1.0;
uniform float opacity = 0.9;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float v = UV.y * 2.0 - 1.0;
	float f = UV.x;
	vec2 q = vec2(UV2.x * grain - TIME * flow, v * 2.1);
	float n = vn(q) * 0.6 + vn(q * 2.3 + 7.0) * 0.4;
	float e = 0.28 + f * 0.92 - abs(v) * 1.05 - rough * (n - 0.42) * (1.75 - f * 0.9);
	e -= smoothstep(0.86, 1.0, f) * v * v * 0.9;           // rounded where it meets the ball
	float a = mix(smoothstep(0.0, 1.05, e), smoothstep(0.2, 0.32, e), crisp);
	vec3 c = mix(edge, core, mix(smoothstep(0.15, 0.95, e), smoothstep(0.42, 0.52, e), crisp));
	c = mix(c, vec3(1.0, 0.97, 0.86) * 1.5, smoothstep(0.8, 1.02, e) * hot);
	if (sparkle > 0.0) {
		vec2 g = vec2(UV2.x * 11.0, v * 2.4);
		vec2 id = floor(g); vec2 u = fract(g) - 0.5 - (vec2(h1(id), h1(id + 9.0)) - 0.5) * 0.5;
		float s = 0.012 / (abs(u.x * u.y) * 6.0 + dot(u, u) * 0.6 + 0.012) - 0.12;
		s = clamp(s, 0.0, 1.0) * step(0.45, h1(id + 3.0)) * smoothstep(0.0, 0.35, f) * smoothstep(1.0, 0.75, abs(v));
		a = max(a, s * sparkle);
		c = mix(c, vec3(1.6), s * sparkle);
	}
	a *= smoothstep(0.0, 0.16, f) * smoothstep(1.0, 0.86, abs(v));
	ALBEDO = c * 1.15;
	ALPHA = clamp(a * opacity * smoothstep(0.0, 0.4, COLOR.a), 0.0, 1.0);
}
