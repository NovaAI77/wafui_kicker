shader_type spatial;
// Rings spreading out over the board from a cup.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.7, 0.2);
uniform float t = 9.0;
uniform float inner = 0.3;       // where the cup's rim is, 0..1 of the disc
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), 3.0);
	float k = 0.0;
	for (int i = 0; i < 2; i++) {
		float at = mix(inner, 0.97, clamp(e - float(i) * 0.22, 0.0, 1.0));
		float w = mix(0.12, 0.035, e);
		k += smoothstep(w, 0.0, abs(r - at)) * (i == 0 ? 1.0 : 0.6);
	}
	float an = atan(p.y, p.x);
	float rays = pow(abs(sin(an * 9.0 + t * 1.5)), 14.0) * smoothstep(inner, inner + 0.05, r) * (1.0 - smoothstep(0.35, 0.95, r)) * (1.0 - e);
	ALBEDO = mix(col, vec3(1.0, 0.95, 0.85), 0.3) * 2.2;
	ALPHA = clamp((k + rays * 0.9) * (1.0 - t) * step(inner * 0.98, r), 0.0, 1.0);
}
