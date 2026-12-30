shader_type spatial;
// Cartoon soccer ball: panel texture with the dark panels recoloured per player, cel shading, one clean highlight.
uniform sampler2D panel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color_a : source_color = vec3(0.72, 0.04, 0.32);
uniform vec3 color_b : source_color = vec3(0.10, 0.015, 0.22);
uniform vec3 color_c : source_color = vec3(0.55, 0.8, 1.0);

uniform vec3 base : source_color = vec3(0.982, 0.977, 1.0);   // the light panels

void fragment() {
	vec3 t = texture(panel_tex, UV).rgb;
	float dark = 1.0 - smoothstep(0.05, 0.35, t.r);            // coloured panels and seams
	float blue = smoothstep(0.02, 0.06, t.b - t.r);            // only the panels are blue
	vec3 panel = mix(color_a, vec3(1.0), 0.06) * 1.15;
	vec3 col = mix(base * smoothstep(0.0, 0.75, t.r), panel, blue * dark);
	col = mix(col, color_b * 0.6, dark * (1.0 - blue) * 0.8);
	ALBEDO = col;
	ROUGHNESS = 0.6;
	SPECULAR = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * 0.24 + color_c * smoothstep(0.5, 0.85, fres) * 0.15;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ramp = smoothstep(0.0, 0.08, ndl) * 0.6 + smoothstep(0.45, 0.53, ndl) * 0.4;
	vec3 l = min(LIGHT_COLOR * ATTENUATION, vec3(1.2));
	DIFFUSE_LIGHT += l * mix(0.08, 0.36, ramp);
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.975, 0.985, dot(NORMAL, hv)) * 0.12;
}
