shader_type spatial;
// Ink outline for props (balls, pins): an inverted hull pushed out along the normals.
render_mode cull_front, unshaded, shadows_disabled;
uniform vec3 ink : source_color = vec3(0.06, 0.02, 0.1);
uniform float width = 0.004;   // metres

void vertex() {
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vp += vn * width * clamp(-vp.z / 2.5, 0.7, 3.0);
	POSITION = PROJECTION_MATRIX * vec4(vp, 1.0);
}

void fragment() {
	ALBEDO = ink;
}
