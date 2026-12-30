shader_type spatial;
// Soft stage-light cone.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.8);
uniform float strength = 0.1;
void fragment() {
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.8);
	ALBEDO = tint;
	ALPHA = strength * edge * pow(clamp(1.0 - UV.y * 2.0, 0.0, 1.0), 1.3);
}
