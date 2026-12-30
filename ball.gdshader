shader_type spatial;
// The ball: one model with real grooves between its 42 panels, and a surface of its own for every ball in the shop.
// The mesh brings: COLOR.r = pentagon, COLOR.g = how deep in a groove, COLOR.b = panel number, CUSTOM0 = middle of the panel.
uniform vec3 color_a : source_color = vec3(0.72, 0.04, 0.32);   // the 12 pentagons
uniform vec3 color_b : source_color = vec3(0.10, 0.015, 0.22);  // the grooves
uniform vec3 color_c : source_color = vec3(0.55, 0.8, 1.0);     // shine round the edge
uniform vec3 base : source_color = vec3(0.982, 0.977, 1.0);     // the 30 hexagons
// 0 leather, 1 muddy leather, 2 citrus, 3 ocean, 4 grape skin, 5 lava, 6 bubblegum, 7 mint chip, 8 night sky, 9 metal
uniform int finish = 0;
varying vec3 dir;
varying flat vec3 mid;

float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return vn(p) * 0.55 + vn(p * 2.1 + 7.0) * 0.3 + vn(p * 4.3 + 19.0) * 0.15; }
vec2 cell(vec3 p) {
	// nearest random dot: how far, and which one
	vec3 i = floor(p); float best = 9.0; float id = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 c = i + vec3(float(x), float(y), float(z));
		vec3 o = c + 0.15 + 0.7 * vec3(h3(c), h3(c + 31.0), h3(c + 67.0));
		float d = distance(p, o);
		if (d < best) { best = d; id = h3(c + 5.0); }
	}
	return vec2(best, id);
}
vec3 studio(vec3 r) {
	// what polished metal sees: bright sky, a warm horizon, dark ground and two soft lamps
	vec3 c = mix(vec3(0.34, 0.27, 0.2), vec3(0.95, 0.86, 0.72), smoothstep(-0.12, 0.1, r.y));
	c = mix(c, vec3(0.62, 0.66, 0.72), smoothstep(0.1, 0.7, r.y));
	c *= mix(0.42, 1.0, smoothstep(-0.55, 0.02, r.y));
	c += vec3(1.5, 1.4, 1.2) * smoothstep(0.86, 0.95, dot(r, normalize(vec3(-0.45, 0.72, 0.55))));
	c += vec3(0.9, 0.8, 0.65) * smoothstep(0.9, 0.96, dot(r, normalize(vec3(0.75, 0.35, 0.5))));
	return c;
}
void vertex() {
	dir = VERTEX;
	mid = CUSTOM0.xyz;
}
void fragment() {
	vec3 d = normalize(dir);
	float pent = step(0.5, COLOR.r);
	float px = max(fwidth(COLOR.g), 0.001);
	float groove = smoothstep(0.62 - px, 0.62 + px, COLOR.g);
	float lip = smoothstep(0.05, 0.4, COLOR.g) * (1.0 - groove);
	float id = COLOR.b * 41.0;
	float soft = clamp(1.0 - length(fwidth(d)) * 26.0, 0.0, 1.0);      // fine detail fades out before it can flicker
	vec3 t = normalize(cross(mid, vec3(0.31, 0.9, 0.27)));
	vec3 bt = cross(mid, t);
	vec2 pl = vec2(dot(d, t), dot(d, bt)) / 0.32;                       // where we are on our own panel: 0 = middle, 1 = rim
	float pr = length(pl);
	vec3 panel = color_a * 1.12;
	vec3 c = mix(base, panel, pent);
	vec3 line = color_b * 0.6;
	vec3 glow = vec3(0.0);
	float gloss = 0.12;
	float bump = 0.0;
	if (finish <= 1) {
		bump = (vn(d * 95.0) - 0.5) * soft;
		c *= 1.0 + bump * 0.09;
		c *= 0.975 + 0.05 * h3(vec3(id, 2.0, 5.0));
		c *= 1.0 - 0.1 * smoothstep(0.55, 1.05, pr);
		if (finish == 1) {
			float m = fbm(d * 3.1 + 4.0);
			float spat = smoothstep(0.575, 0.6, m + 0.09 * vn(d * 17.0) - 0.04);
			c = mix(c, mix(vec3(0.2, 0.105, 0.045), vec3(0.3, 0.17, 0.08), vn(d * 24.0)), spat * 0.72);
			vec2 dr = cell(d * 9.0);
			c = mix(c, vec3(0.24, 0.13, 0.06), smoothstep(0.16, 0.12, dr.x) * step(0.62, dr.y) * 0.65);
			gloss = 0.05;
		}
	} else if (finish == 2) {
		// peel on the hexagons, a slice of fruit on every pentagon
		vec2 pore = cell(d * 26.0);
		vec3 peel = panel * (1.0 - 0.2 * smoothstep(0.28, 0.1, pore.x) * soft) * (0.92 + 0.16 * fbm(d * 3.0));
		float a = atan(pl.y, pl.x) / TAU * 8.0;
		float wedge = abs(fract(a) - 0.5) * 2.0;
		float wall = max(smoothstep(0.86, 0.9, wedge + 0.05 / max(pr, 0.05) * 0.6), smoothstep(0.74, 0.78, pr));
		vec3 juice = mix(panel, color_c, 0.35 + 0.35 * vn(vec3(pl * 14.0, a))) * 1.05;
		vec3 slice = mix(juice, vec3(0.96, 1.0, 0.86), max(wall, smoothstep(0.12, 0.08, pr)));
		slice = mix(slice, panel * 0.8, smoothstep(0.86, 0.9, pr));
		c = mix(peel, slice, pent);
		gloss = 0.3;
	} else if (finish == 3) {
		vec3 q = d * 2.4 + 0.5 * vec3(vn(d * 3.0), vn(d * 3.0 + 9.0), vn(d * 3.0 + 21.0));
		float w = sin(q.y * 11.0 + 2.6 * vn(q * 1.7) + sin(q.x * 5.0));
		float w2 = sin(q.y * 11.0 + 2.6 * vn(q * 1.7) + sin(q.x * 5.0) - 0.7);
		c = mix(color_a * 0.42, color_a * 1.15, smoothstep(-0.9, 0.9, w));
		c = mix(c, color_c, smoothstep(0.78, 0.84, w2) * 0.75);
		c = mix(c, vec3(1.0), smoothstep(0.93, 0.96, w));
		c = mix(c, mix(color_c, vec3(1.0), 0.55), pent * 0.72);
		gloss = 0.4;
	} else if (finish == 4) {
		float bloom = fbm(d * 5.0);
		c = mix(mix(panel, color_c, 0.12), panel * 0.42, smoothstep(0.1, 1.05, pr));
		c = mix(c, color_c, smoothstep(0.5, 0.75, bloom) * 0.2);
		c = mix(c, mix(color_c, panel, 0.25) * (1.0 - 0.3 * smoothstep(0.2, 1.0, pr)), pent);
		gloss = 0.7;
	} else if (finish == 5) {
		float n = fbm(d * 4.2);
		float crack = abs(vn(d * 6.0 + 2.0 * n) - 0.5) * 2.0;
		float hot = smoothstep(0.2, 0.0, crack) + smoothstep(0.62, 0.78, n) * 0.5;
		float beat = 0.8 + 0.2 * sin(TIME * 2.2 + id * 1.7);
		vec3 crust = mix(vec3(0.05, 0.022, 0.015), vec3(0.15, 0.06, 0.035), vn(d * 22.0));
		c = mix(crust, color_a, clamp(hot, 0.0, 1.0));
		vec3 fire = mix(color_a, color_c, clamp(hot * 0.7, 0.0, 1.0));
		glow = fire * clamp(hot, 0.0, 1.0) * 1.25 * beat;
		c = mix(c, mix(color_a, color_c, 0.35 * (1.0 - pr)), pent);
		glow = mix(glow, mix(color_a, color_c, smoothstep(0.9, 0.0, pr) * 0.8) * 0.8 * beat, pent);
		line = color_a;
		glow = mix(glow, mix(color_a, color_c, 0.45) * 1.5 * beat, groove);
	} else if (finish == 6) {
		float s = sin((d.x + d.y * 0.6) * 8.0 + 3.4 * fbm(d * 2.2));
		c = mix(base, panel, smoothstep(-0.12, 0.12, s) * 0.62);
		c = mix(c, panel, pent);
		c = mix(c, vec3(1.0), pent * smoothstep(0.3, 0.26, length(pl - vec2(-0.25, 0.3))) * 0.6);
		gloss = 0.8;
	} else if (finish == 7) {
		vec2 ch = cell(d * 7.0 + 0.35 * vn(d * 13.0));
		float r = 0.13 + 0.17 * ch.y;
		float chip = smoothstep(r + 0.03, r, ch.x) * step(0.34, ch.y);
		vec3 choc = color_a * (0.85 + 0.35 * vn(d * 12.0));
		c = mix(base * (0.95 + 0.08 * fbm(d * 7.0)), choc, chip);
		c = mix(c, choc, pent);
		c = mix(c, mix(choc, vec3(1.0), 0.3), pent * smoothstep(0.03, 0.0, abs(sin(pl.x * 5.0 + sin(pl.y * 6.0)) * 0.3)) * 0.6);
		gloss = 0.35;
	} else if (finish == 8) {
		float neb = fbm(d * 2.6 + 3.0);
		c = mix(vec3(0.012, 0.014, 0.05), base, smoothstep(0.38, 0.72, neb));
		c = mix(c, color_c, smoothstep(0.6, 0.8, neb) * 0.35);
		vec2 st = cell(d * 13.0);
		float tw = 0.65 + 0.35 * sin(TIME * 3.0 + st.y * 60.0);
		float star = smoothstep(0.05 + 0.1 * st.y, 0.0, st.x) * step(0.35, st.y);
		glow = mix(vec3(1.0), color_a, step(0.75, st.y)) * star * 1.6 * tw;
		// a gold star on every pentagon
		float a = atan(pl.y, pl.x);
		float k = cos(floor(0.5 + a / TAU * 5.0) * TAU / 5.0 - a) * pr;
		float k2 = cos(floor(a / TAU * 5.0) * TAU / 5.0 + PI / 5.0 - a) * pr;
		float five = smoothstep(0.02, -0.02, min(max(k * 0.62 + abs(sin(floor(0.5 + a / TAU * 5.0) * TAU / 5.0 - a)) * pr * 1.0 - 0.34, 0.0) + 0.0, 1.0) - 0.005 + 0.0 * k2);
		c = mix(c, color_a, pent * five);
		glow = mix(glow, color_a * 0.45, pent * five);
		line = color_a * 0.75;
		gloss = 0.35;
	} else {
		vec3 n = NORMAL;
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
		float brushed = (vn(vec3(pl * vec2(6.0, 70.0), id)) - 0.5) * soft;
		vec3 env = studio(normalize(r + brushed * 0.05));
		vec3 metal = mix(base, color_a, pent);
		c = metal * env * 1.05;
		c += color_c * smoothstep(1.25, 2.1, env.r) * 0.45;
		c = mix(c, color_c * 1.05, lip * 0.45);                         // polished edge along every groove
		line = color_b * (0.75 + 0.5 * env.r);
		float f = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
		c += color_c * f * 0.3;
		glow = c * 0.34;
		// a glint that wanders over it
		vec2 gl = cell(d * 4.0);
		glow += color_c * smoothstep(0.1, 0.0, gl.x) * pow(max(sin(TIME * 1.6 + gl.y * 40.0), 0.0), 12.0) * 1.6;
		gloss = 0.9;
	}
	if (finish != 9) {
		c = mix(c, c * 1.1 + 0.02, lip);
		if (finish != 5) glow *= 1.0 - groove;
	}
	c = mix(c, line, groove);
	ALBEDO = max(c, vec3(0.0));
	ROUGHNESS = 0.6;
	SPECULAR = gloss;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * 0.24 + glow + color_c * smoothstep(0.5, 0.85, fres) * 0.15 * (1.0 - groove);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ramp = smoothstep(0.0, 0.08, ndl) * 0.6 + smoothstep(0.45, 0.53, ndl) * 0.4;
	vec3 l = min(LIGHT_COLOR * ATTENUATION, vec3(1.2));
	DIFFUSE_LIGHT += l * mix(0.08, 0.36, ramp);
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.972, 0.985, dot(NORMAL, hv)) * 0.3;
}
