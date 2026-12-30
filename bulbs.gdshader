shader_type spatial;
// Light bulbs around the sign, steadily lit.
render_mode unshaded;
varying flat float id;
void vertex() { id = float(INSTANCE_ID); }
void fragment() {
	ALBEDO = vec3(1.35, 1.12, 0.72);
}
