shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://zen_sky.gdshaderinc"
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() { ALBEDO = zen_sky(normalize(dir)); }
