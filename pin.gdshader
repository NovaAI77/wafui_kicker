shader_type spatial;
// Bowling pin: the painted texture, with its four colour areas swapped for a character pack's own colours.
render_mode diffuse_toon, specular_toon;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float recolor = 0.0;                 // 0 = the pin as painted
uniform vec3 body : source_color = vec3(0.93, 0.93, 0.95);
uniform vec3 panels : source_color = vec3(0.95, 0.03, 0.38);
uniform vec3 stripe : source_color = vec3(0.03, 0.6, 0.73);
uniform vec3 crown : source_color = vec3(0.9, 0.62, 0.07);
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	if (recolor > 0.5) {
		float hi = max(t.r, max(t.g, t.b));
		float lo = min(t.r, min(t.g, t.b));
		float sat = (hi - lo) / max(hi, 0.001);
		float lit = smoothstep(0.04, 0.2, hi);                       // the dark seams stay dark
		float colour = smoothstep(0.35, 0.6, sat) * lit;
		float pink = colour * step(t.g, t.r) * step(t.g, t.b);
		float blue = colour * step(t.r, t.g) * step(t.r, t.b);
		float gold = colour * step(t.b, t.g) * step(t.g, t.r) * (1.0 - pink);
		float white = lit * (1.0 - smoothstep(0.35, 0.6, sat));
		// keep the paint's own light and shade
		vec3 c = t * (1.0 - clamp(pink + blue + gold + white, 0.0, 1.0));
		c += body * clamp(hi / 0.85, 0.0, 1.1) * white + panels * clamp(hi / 0.86, 0.0, 1.1) * pink;
		c += stripe * clamp(hi / 0.5, 0.0, 1.1) * blue + crown * clamp(hi / 0.78, 0.0, 1.1) * gold;
		t = c;
	}
	ALBEDO = t * vec3(0.9, 0.88, 0.93);
	ROUGHNESS = 0.4;
}
