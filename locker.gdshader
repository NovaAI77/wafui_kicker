shader_type spatial;
render_mode unshaded, shadows_disabled;
// The locker room picture. The red shirt and the red name sign take the girl's own colour.
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec3 team : source_color = vec3(0.85, 0.2, 0.2);
uniform float own = 0.0;        // 0 = leave the red as painted
void fragment() {
	vec3 c = texture(art, UV).rgb;
	vec2 p = UV * vec2(1680.0, 960.0);
	float in_area = step(436.0, p.x) * step(p.x, 612.0) * step(380.0, p.y) * step(p.y, 604.0)
		+ step(520.0, p.x) * step(p.x, 660.0) * step(184.0, p.y) * step(p.y, 231.0);
	float hi = max(c.r, max(c.g, c.b));
	float sat = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001);
	float red = smoothstep(0.72, 0.9, sat) * step(c.b, c.r) * min(in_area, 1.0) * own;
	ALBEDO = mix(c, team * c.r * 1.25, red);
}
