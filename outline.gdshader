shader_type spatial;
// Inverted-hull ink outline. Needs smooth normals (main.gd welds them at load).
render_mode cull_front, unshaded, shadows_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float darken = 0.62;
uniform float width = 0.0021;   // metres

void vertex() {
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	// thin out with distance so she doesn't turn into a blob far away
	float w = width * clamp(-vp.z / 2.5, 0.6, 2.2);
	vp += vn * w;
	POSITION = PROJECTION_MATRIX * vec4(vp, 1.0);
}

void fragment() {
	// ink takes a dark shade of the surface colour, so gaps in the hair read as hair, not black holes
	vec3 c = texture(albedo_tex, UV).rgb;
	ALBEDO = c * c * darken * vec3(0.34, 0.2, 0.24);
}
