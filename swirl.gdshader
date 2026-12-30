shader_type spatial;
// Ribbons of light winding up out of a cup. Sits on an open tube round the hole; UV.x round it, UV.y from top (0) to bottom (1).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.7, 0.2);
uniform float t = 9.0;           // 0..1 through the effect
uniform float arms = 3.0;
void fragment() {
	float up = 1.0 - UV.y;
	float front = (1.0 - pow(1.0 - clamp(t * 1.35, 0.0, 1.0), 2.2)) * 1.12;
	float a = UV.x * arms - up * 1.15 * arms + t * 3.6;
	float d = abs(fract(a) - 0.5) * 2.0;                  // 1 on the ribbon
	float wide = mix(0.6, 0.2, up);
	float core = smoothstep(1.0 - wide * 0.35, 1.0, d);
	float soft = smoothstep(1.0 - wide, 1.0, d);
	float body = smoothstep(front - 0.75, front, up) * (1.0 - smoothstep(front, front + 0.05, up));
	float fade = 1.0 - smoothstep(0.55, 1.0, t);
	// little glints riding along the ribbons
	float g = fract(sin(dot(floor(vec2(UV.x * 60.0, up * 26.0 - t * 30.0)), vec2(12.99, 78.23))) * 43758.5);
	float glint = step(0.965, g) * soft * 2.5;
	float k = (soft * 0.55 + core * 1.6 + glint) * body * fade;
	ALBEDO = mix(col, vec3(1.0, 0.97, 0.88), core * 0.7) * 1.8;
	ALPHA = clamp(k, 0.0, 1.0);
}
