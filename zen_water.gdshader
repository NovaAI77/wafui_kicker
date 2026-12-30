shader_type spatial;
// Still water: the sky mirrored, gently broken by slow ripples, with soft rings.
render_mode unshaded, shadows_disabled;
#include "res://zen_sky.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.16, 0.3, 0.4);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float t = TIME * 0.5;
	float far = length(wp - CAMERA_POSITION_WORLD);
	float calm = 1.0 / (1.0 + far * 0.06);
	vec2 n = vec2(cos(p.x * 1.7 + p.y * 0.6 + t) + 0.6 * cos(p.x * 3.9 - p.y * 2.1 - t * 1.4), cos(p.y * 1.4 - p.x * 0.5 - t * 0.8) + 0.6 * cos(p.y * 4.3 + p.x * 1.7 + t * 1.2)) * 0.022 * calm;
	// rings where petals land
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		float cyc = TIME * 0.16 + k * 0.2;
		vec2 c = (vec2(zhash(vec2(floor(cyc), k)), zhash(vec2(k, floor(cyc) + 3.0))) - vec2(0.5, 0.62)) * vec2(13.0, 24.0);
		float r = length(p - c);
		float life = fract(cyc);
		n += normalize(p - c + 0.001) * sin((r - life * 2.6) * 16.0) * smoothstep(0.35, 0.0, abs(r - life * 2.6)) * (1.0 - life) * 0.05;
	}
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 r = reflect(v, normalize(vec3(n.x, 1.0, n.y)));
	r.y = abs(r.y);
	float f = 0.35 + 0.65 * pow(1.0 - clamp(-v.y, 0.0, 1.0), 2.5);
	ALBEDO = mix(deep, zen_sky(r), f);
}
