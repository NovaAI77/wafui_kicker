shader_type spatial;
// Padded lane bumper: stitched vinyl with white piping, a dark kick strip, and a light channel on top that chases towards the pins.
render_mode specular_disabled;
uniform vec3 base : source_color = vec3(0.95, 0.2, 0.55);
uniform vec3 glow : source_color = vec3(1.0, 0.45, 0.75);
uniform float h = 0.22;
uniform float bent = 0.0;     // 1 = a curved bumper: across and along come from the UVs
varying vec3 lp;
void vertex() { lp = bent > 0.5 ? vec3(UV.x, VERTEX.y, UV.y) : VERTEX; }
void fragment() {
	float seg = 0.92;
	float z = lp.z / seg;
	float fz = fract(z);
	float ez = fwidth(z) + 0.004;
	float far = smoothstep(0.02, 0.12, fwidth(z));
	// each cushion puffs up between its seams
	float puff = mix(0.78 + 0.3 * pow(clamp(sin(fz * 3.14159), 0.0, 1.0), 0.35), 1.0, far);
	vec3 c = base * puff;
	float seam = 1.0 - smoothstep(0.008, 0.008 + ez, min(fz, 1.0 - fz));
	c = mix(c, base * 0.35, seam * (1.0 - far));
	// slanted white flashes on every other cushion
	float s = fract((lp.z + lp.y * 0.9) / (seg * 2.0));
	float es = fwidth(s) + 0.002;
	float flash = smoothstep(0.13, 0.13 + es, s) * (1.0 - smoothstep(0.19, 0.19 + es, s)) + smoothstep(0.22, 0.22 + es, s) * (1.0 - smoothstep(0.25, 0.25 + es, s));
	float ey = fwidth(lp.y) + 0.0008;
	float side = smoothstep(0.055, 0.055 + ey, lp.y) * (1.0 - smoothstep(0.135, 0.135 + ey, lp.y));
	c = mix(c, vec3(1.0, 0.96, 1.0), flash * side * 0.92);
	// piping and kick strip
	c = mix(c, vec3(1.0, 0.95, 1.0), 1.0 - smoothstep(0.004, 0.004 + ey, abs(lp.y - 0.145)));
	c = mix(vec3(0.09, 0.05, 0.2), c, smoothstep(0.045, 0.045 + ey, lp.y));
	// light channel
	float ex = fwidth(lp.x) + 0.0008;
	float ch = (1.0 - smoothstep(0.03, 0.03 + ex, abs(lp.x))) * step(h * 0.86, lp.y) * step(lp.z, -0.02);
	ALBEDO = mix(c, vec3(0.0), ch);
	EMISSION = c * 0.16 * (1.0 - ch) + ch * glow * 0.95;
	ROUGHNESS = 0.8;
}
