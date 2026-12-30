shader_type spatial;
// Light ribbon: white-hot middle, coloured body, soft halo. UV.y runs across it, COLOR.a is how strong it is.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float body = smoothstep(0.34, 0.2, d);
	float halo = pow(clamp(1.0 - d, 0.0, 1.0), 2.2) * 0.62;
	float hot = smoothstep(0.1, 0.02, d) * COLOR.a * UV.x;
	ALBEDO = mix(pow(max(COLOR.rgb, vec3(0.0)), vec3(1.35)) * 1.5, vec3(1.7), hot * 0.75);
	ALPHA = clamp(max(body, halo) * COLOR.a, 0.0, 1.0);
}
