shader_type spatial;
// Short artificial turf drawn as stacked shells: layer 0 is the ground, higher layers keep only the blade tips.
render_mode cull_back;
uniform float layer = 0.0;           // 0 = ground .. 1 = tips
uniform float height = 0.02;
uniform vec3 dark : source_color = vec3(0.03, 0.20, 0.09);
uniform vec3 light_a : source_color = vec3(0.36, 0.78, 0.26);
uniform vec3 light_b : source_color = vec3(0.17, 0.58, 0.22);
uniform vec3 paint : source_color = vec3(0.95, 0.97, 1.0);
uniform float lane_w = 1.5;
uniform float pitch = 1.8;
uniform float lanes = 1.0;           // lanes each side of the middle
uniform float marks = 1.0;

varying vec3 wpos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	VERTEX.y += layer * height;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float painted(vec2 p) {
	float e = fwidth(p.y) + 0.004;
	float line = 1.0 - smoothstep(0.035, 0.035 + e, abs(p.y + 0.18));         // kick line
	float lx = p.x - clamp(round(p.x / pitch), -lanes, lanes) * pitch;
	float inside = 1.0 - step(lane_w * 0.5, abs(lx));
	float ex = fwidth(p.x) + 0.004;
	float m = line * inside;
	// chevrons pointing at the pins
	for (int i = 0; i < 3; i++) {
		float cz = -5.0 - float(i) * 0.55;
		float d = abs(p.y - cz - abs(lx) * 0.8);
		m = max(m, (1.0 - smoothstep(0.045, 0.045 + e, d)) * (1.0 - smoothstep(0.3, 0.3 + ex, abs(lx))));
	}
	// line across in front of the pins
	m = max(m, (1.0 - smoothstep(0.03, 0.03 + e, abs(p.y + 17.3))) * inside);
	if (marks < 0.5) {
		// painted pitch markings on the run-up: arc, spot and a big star
		vec2 q = p - vec2(0.0, 0.05);
		float rr = length(q);
		float ea = fwidth(rr) + 0.004;
		float a = 1.0 - smoothstep(0.035, 0.035 + ea, abs(rr - 1.35));
		return a * 0.9;
	}
	return m;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 cell = p / 0.012;
	float px = max(length(dFdx(cell)), length(dFdy(cell)));
	float far = smoothstep(0.45, 1.5, px);          // blades melt into flat colour before they can shimmer
	vec2 id = floor(cell);
	float h = hash(id);
	vec2 off = (vec2(hash(id + 7.1), hash(id + 3.7)) - 0.5) * 0.4;
	float r = length(fract(cell) - 0.5 - off - (vec2(h, hash(id + 1.9)) - 0.5) * layer * 0.5);
	if (layer > 0.0) {
		if (far > 0.95 || r > 0.62 * (1.0 - layer / (0.45 + h * 0.6))) {
			discard;
		}
	}
	// mowing stripes across the lane
	float s = sin(p.y * 3.14159 / 1.3);
	float stripe = smoothstep(-0.12, 0.12, s);
	vec3 tip = mix(light_b, light_a, stripe) * mix(0.86, 1.14, hash(id + 11.0) * (1.0 - far) + 0.5 * far);
	tip *= mix(0.92, 1.08, hash(floor(p * 3.0)) * 0.3 + 0.35);
	tip = mix(tip, paint, painted(p) * 0.92);
	float depth = mix(0.2 + 0.8 * layer, 0.8, far);
	vec3 c = mix(mix(dark, tip, 0.35), tip, depth);
	ALBEDO = c;
	// the walls press a soft shadow into the turf beside them
	float lx2 = abs(p.x - clamp(round(p.x / pitch), -lanes, lanes) * pitch);
	float edge = marks * smoothstep(lane_w * 0.5 - 0.22, lane_w * 0.5, lx2);
	ALBEDO *= 1.0 - 0.45 * edge;
	EMISSION = c * 0.05;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
