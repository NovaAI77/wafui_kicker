shader_type spatial;
// Looking down into a cup: the eye's ray is followed into a real well, so it has walls and a bottom from every angle.
render_mode unshaded;
uniform vec3 col : source_color = vec3(1.0, 0.3, 0.2);
uniform float hit = 99.0;
uniform float radius = 0.4;
uniform float deep = 0.55;
varying vec3 lp;
varying vec3 eye;
void vertex() {
	lp = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec3 d = normalize(lp - eye);
	vec2 p = lp.xz;
	// where the ray meets the round wall
	float a = max(dot(d.xz, d.xz), 1e-5);
	float b = dot(p, d.xz);
	float c = dot(p, p) - radius * radius;
	float t = (-b + sqrt(max(b * b - a * c, 0.0))) / a;
	float down = -d.y * t;
	float floor_t = deep / max(-d.y, 0.001);
	bool bottom = down > deep;
	float depth = bottom ? 1.0 : down / deep;
	vec2 fp = p + d.xz * floor_t;
	float pop = exp(-hit * 2.6);
	// painted staves on the wall, light falling away with depth, one glowing hoop part way down
	vec2 wp = p + d.xz * t;
	float an = atan(wp.y, wp.x) / 6.28318 * 28.0;
	float stave = smoothstep(0.03, 0.09, abs(fract(an) - 0.5));
	float hoop = exp(-pow((depth - 0.42) * 16.0, 2.0));
	float drop_ring = exp(-pow((depth - fract(hit * 1.4)) * 7.0, 2.0)) * exp(-hit * 1.5);
	vec3 wall = col * (0.5 * pow(1.0 - depth, 2.4) + 0.012) * mix(0.72, 1.0, stave) + col * hoop * 0.42;
	vec3 base = col * 0.03 * (1.0 - length(fp) / radius * 0.6);
	ALBEDO = (bottom ? base : wall) + col * (pop * (bottom ? 0.9 : 1.3) + (bottom ? 0.0 : drop_ring * 1.6));
}
