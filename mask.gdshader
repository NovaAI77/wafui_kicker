shader_type spatial;
// Soft painted sunset mural for the masking unit above the pins (no hard pixels).
render_mode unshaded;

uniform float aspect = 9.0;
uniform float energy = 1.0;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float vnoise(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

void fragment() {
	vec2 uv = vec2((UV.x - 0.5) * aspect, 1.0 - UV.y);
	// dusk sky
	vec3 col = mix(vec3(0.95, 0.45, 0.42), vec3(0.42, 0.2, 0.5), smoothstep(0.05, 0.6, uv.y));
	col = mix(col, vec3(0.06, 0.05, 0.18), smoothstep(0.5, 1.0, uv.y));
	// low sun with a wide soft glow
	float d = length(uv - vec2(0.0, 0.22));
	col += vec3(1.0, 0.6, 0.35) * 0.55 * exp(-d * 2.2);
	col = mix(col, vec3(1.0, 0.86, 0.6), smoothstep(0.24, 0.225, d));
	// thin clouds
	float cl = vnoise(uv.x * 1.3 + 3.0) * 0.5 + vnoise(uv.x * 3.1) * 0.25;
	float band = smoothstep(0.06, 0.0, abs(uv.y - (0.42 + cl * 0.18)));
	col = mix(col, vec3(1.0, 0.62, 0.55), band * 0.35);
	// two layers of soft hills
	float h1 = 0.16 + 0.1 * vnoise(uv.x * 1.1 + 10.0) + 0.03 * vnoise(uv.x * 4.0);
	float h2 = 0.08 + 0.07 * vnoise(uv.x * 1.7 + 40.0) + 0.02 * vnoise(uv.x * 6.0 + 2.0);
	col = mix(col, vec3(0.3, 0.16, 0.38), smoothstep(h1 + 0.004, h1 - 0.004, uv.y));
	col = mix(col, vec3(0.1, 0.06, 0.2), smoothstep(h2 + 0.004, h2 - 0.004, uv.y));
	ALBEDO = col * energy;
}
