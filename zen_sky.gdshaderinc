// One painted sky used twice: on the dome, and mirrored in the water.
uniform vec3 sky_top : source_color = vec3(0.45, 0.55, 0.78);
uniform vec3 sky_mid : source_color = vec3(0.98, 0.78, 0.74);
uniform vec3 sky_low : source_color = vec3(1.0, 0.9, 0.78);
uniform vec3 hill : source_color = vec3(0.42, 0.44, 0.62);
uniform vec3 sun_col : source_color = vec3(1.0, 0.93, 0.82);
uniform float stars = 0.0;

float zhash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float ridge(float a, float k) {
	return sin(a * 3.0 + k * 1.7) * 0.5 + sin(a * 7.0 + k * 4.1) * 0.27 + sin(a * 13.0 - k * 2.3) * 0.13 + sin(a * 29.0 + k) * 0.05;
}

vec3 zen_sky(vec3 d) {
	float h = d.y;
	float ang = atan(d.x, -d.z);
	vec3 c = mix(sky_low, sky_mid, smoothstep(0.0, 0.2, h));
	c = mix(c, sky_top, smoothstep(0.12, 0.75, h));
	if (stars > 0.0) {
		vec2 g = vec2(ang * 40.0, h * 60.0);
		float s = zhash(floor(g));
		c += vec3(0.9, 0.92, 1.0) * step(0.975, s) * smoothstep(0.22, 0.0, length(fract(g) - 0.5)) * stars * smoothstep(0.08, 0.3, h) * (0.6 + 0.4 * sin(s * 300.0));
	}
	// long thin clouds drifting
	float cl = sin(ang * 5.0 + h * 26.0 + TIME * 0.012) * 0.5 + sin(ang * 9.0 - h * 44.0 - TIME * 0.018) * 0.5;
	c = mix(c, mix(sun_col, sky_mid, 0.35), smoothstep(0.35, 1.0, cl) * smoothstep(0.05, 0.16, h) * smoothstep(0.5, 0.2, h) * 0.4);
	// big soft sun or moon straight down the lane
	float sd = distance(d, normalize(vec3(0.0, 0.17, -1.0)));
	c += sun_col * exp(-sd * 6.0) * 0.35;
	c = mix(c, sun_col * 1.12, smoothstep(0.108, 0.103, sd));
	// three rows of hills fading into the mist
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float top = 0.105 - k * 0.032 + ridge(ang, k * 2.0 + 1.0) * (0.05 - k * 0.012);
		float in_hill = smoothstep(top + 0.0018, top - 0.0018, h);
		vec3 hc = mix(mix(sky_mid, hill, 0.35 + k * 0.28), sky_low, smoothstep(top, top - 0.12, h) * 0.65);
		c = mix(c, hc, in_hill);
	}
	return c * 1.22;
}
