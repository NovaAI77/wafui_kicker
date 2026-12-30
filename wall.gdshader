shader_type spatial;
// Cartoon arcade wall: colour gradient, big soft halftone, scattered stars and balls, padded wainscot at the bottom.
render_mode specular_disabled;
uniform vec3 low : source_color = vec3(0.45, 0.16, 0.62);
uniform vec3 high : source_color = vec3(0.13, 0.08, 0.38);
uniform vec3 accent : source_color = vec3(0.95, 0.25, 0.65);
uniform vec3 second : source_color = vec3(0.2, 0.8, 1.0);
uniform float quilt = 0.0;          // 1 = quilted velvet with gold studs (VIP Room)
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float seg = 6.28318 / 5.0;
	a = abs(mod(a + seg * 0.5, seg) - seg * 0.5) / (seg * 0.5);
	return length(p) - r * mix(1.0, 0.5, smoothstep(0.0, 1.0, a));
}

void fragment() {
	vec2 p = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, wp.y);
	float h = clamp(p.y / 4.6, 0.0, 1.0);
	vec3 c = mix(low, high, smoothstep(0.15, 0.85, h));
	// halftone fading upwards
	vec2 g = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * p / 0.13;
	float d = length(fract(g) - 0.5);
	float rad = 0.42 * (1.0 - smoothstep(0.15, 0.75, h));
	float e = fwidth(g.x) + fwidth(g.y) + 0.02;
	c = mix(c, c * 1.35 + accent * 0.05, 1.0 - smoothstep(rad - e, rad + e, d));
	// scattered stars and rings
	vec2 q = p / 0.95;
	vec2 id = floor(q);
	vec2 o = vec2(hash(id), hash(id + 4.2)) * 0.5 + 0.25;
	vec2 l = fract(q) - o;
	float k = hash(id + 9.7);
	float e2 = fwidth(q.x) + fwidth(q.y) + 0.004;
	float shape = k < 0.45 ? star(l, 0.13 + k * 0.1) : abs(length(l) - 0.1) - 0.022;
	vec3 sc = mix(accent, second, step(0.5, hash(id + 2.2)));
	c = mix(c, sc, (1.0 - smoothstep(-e2, e2, shape)) * 0.42 * step(0.3, hash(id + 6.1)));
	// padded wainscot
	if (p.y < 0.66) {
		float u = fract(p.x / 0.6);
		float puff = sin(u * 3.14159);
		c = mix(accent * 0.35, accent * 0.78, smoothstep(0.0, 0.5, puff)) * mix(0.75, 1.05, p.y / 0.66);
		c *= 1.0 + 0.25 * smoothstep(0.8, 0.85, puff) * step(0.38, p.y) * step(p.y, 0.55);
	}
	if (quilt > 0.5) {
		// diamond-tufted velvet above, dark lacquer panels with gold trim below
		vec2 k = vec2(p.x / 0.44 + p.y / 0.6, p.x / 0.44 - p.y / 0.6);
		vec2 f = fract(k);
		vec2 s = min(f, 1.0 - f);
		float fold = min(s.x, s.y);
		float ek = fwidth(k.x) + fwidth(k.y);
		float soft = smoothstep(0.15, 0.7, ek);
		float puffy = mix(pow(clamp(fold * 2.0, 0.0, 1.0), 0.45), 0.72, soft);
		float sheen = 0.5 + 0.5 * dot(normalize(vec2(f.x - 0.5, f.y - 0.5) + 0.0001), normalize(vec2(1.0, -1.0)));
		vec3 v = mix(low, high, smoothstep(0.2, 0.95, h));
		c = v * mix(0.3, 1.15, puffy) * mix(0.75, 1.3, mix(sheen, 0.5, soft));
		vec2 nd = (fract(k + 0.5) - 0.5);
		vec2 np = vec2((nd.x + nd.y) * 0.22, (nd.x - nd.y) * 0.3);
		float en = fwidth(np.x) + fwidth(np.y) + 0.001;
		c = mix(c, accent * 1.25, (1.0 - smoothstep(0.02 - en, 0.02 + en, length(np))) * (1.0 - soft));
		if (p.y < 0.9) {
			float u2 = fract(p.x / 1.2);
			vec2 q2 = vec2(min(u2, 1.0 - u2) * 1.2, min(p.y, 0.9 - p.y));
			float m = min(q2.x, q2.y);
			float e3 = fwidth(m) + 0.001;
			c = mix(high * 0.8, high * 1.5 + vec3(0.015), smoothstep(0.0, 0.9, p.y));
			c = mix(c, accent, (smoothstep(0.1 - e3, 0.1, m) - smoothstep(0.115, 0.115 + e3, m)) * 0.8);
			c = mix(c, accent * 1.15, smoothstep(0.875 - e3, 0.875, p.y));
		}
	}
	ALBEDO = c;
	EMISSION = c * 0.22;
	ROUGHNESS = 1.0;
}
