shader_type spatial;
// Printed artwork on the sides of an arcade machine, the right way round on both sides.
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = vec2((p.z + 0.40) / 0.86, 1.0 - p.y / 2.03);
	if (p.x > 0.0) { uv.x = 1.0 - uv.x; }
	vec3 c = texture(art, uv).rgb;
	ALBEDO = c;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
	EMISSION = c * 0.2;
}
