shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;
// Solid bits thrown out by a hit (coins, chips, grapes, confetti): each one tumbles about its own axis.
uniform float shiny = 0.0;
uniform float spin = 9.0;
void vertex() {
	float s = fract(float(INSTANCE_ID) * 0.61803);
	vec3 k = normalize(vec3(sin(s * 40.0), cos(s * 71.0), sin(s * 97.0 + 1.0)) + 0.001);
	float a = s * 20.0 + INSTANCE_CUSTOM.y * spin * (0.6 + s);
	vec3 v = VERTEX; vec3 n = NORMAL;
	VERTEX = v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
	NORMAL = n * cos(a) + cross(k, n) * sin(a) + k * dot(k, n) * (1.0 - cos(a));
}
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	c *= mix(1.0, 0.55 + 0.75 * smoothstep(-0.2, 0.7, r.y), shiny);
	c += vec3(1.0, 0.9, 0.6) * smoothstep(0.8, 0.92, r.y) * shiny * 0.8;
	ALBEDO = c;
	EMISSION = c * 0.3;
	ROUGHNESS = 0.5;
}
