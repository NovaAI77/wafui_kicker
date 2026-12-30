shader_type sky;
// What the figure is lit by and reflects: the locker-room picture in front of and behind it, light panels above, grass below.
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
void sky() {
	vec3 d = EYEDIR;
	float z = max(abs(d.z), 0.18);
	vec2 p = vec2(d.x * sign(d.z) * -1.0, -d.y) / z;
	vec2 uv = clamp(vec2(0.5, 0.46) + p * vec2(0.42, 0.6), 0.02, 0.98);
	vec3 room = texture(art, uv).rgb * (d.z > 0.0 ? 0.75 : 1.1);
	vec3 side = vec3(0.36, 0.24, 0.16);
	vec3 c = mix(side, room, smoothstep(0.1, 0.4, abs(d.z)));
	c = mix(c, vec3(0.72, 0.69, 0.64), smoothstep(0.42, 0.62, d.y));
	c = mix(c, vec3(0.13, 0.2, 0.07), smoothstep(-0.35, -0.6, d.y));
	vec2 l = d.xz / max(d.y, 0.05);
	float panel = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 o = abs(l - vec2(i % 2 == 0 ? -0.75 : 0.75, i < 2 ? 0.55 : -0.6)) - vec2(0.34, 0.2);
		panel = max(panel, smoothstep(0.05, -0.05, max(o.x, o.y)));
	}
	c += vec3(1.0, 0.95, 0.86) * 6.5 * panel * step(0.05, d.y);
	// a tall soft window behind the camera, for a clean catch-light in the eyes
	vec2 w = abs(p - vec2(0.75, -0.55)) - vec2(0.24, 0.42);
	c += vec3(1.0, 0.97, 0.92) * 5.0 * smoothstep(0.06, -0.06, max(w.x, w.y)) * step(0.0, d.z);
	COLOR = c;
}
