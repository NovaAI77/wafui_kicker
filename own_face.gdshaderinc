// A face drawn onto plain skin. Added to whichever material the skin already has, so light falls on it the same way.
// of_* are set by own_face.gd. p counts from the middle of the face: 16 is the edge of the face, up is up.

uniform vec4 of_eye = vec4(4.0, 4.6, 0.9, 1.0);      // half width, half height, how open, iris size
uniform vec4 of_eye2 = vec4(0.0, 0.7, 0.0, 0.0);     // tilt, lash, kind (0 drawn, 1 cartoon, 2 dots), shift apart
uniform vec4 of_place = vec4(7.0, 0.5, -10.0, 1.0);  // eyes apart, eyes up, mouth up, size of everything
uniform vec3 of_iris : source_color = vec3(0.2, 0.5, 0.9);
uniform vec3 of_hair : source_color = vec3(0.3, 0.18, 0.1);
uniform vec3 of_lips : source_color = vec3(0.75, 0.25, 0.28);
uniform vec4 of_brow = vec4(0.55, 1.2, 1.0, 0.0);    // thickness, arch, seen, angle
uniform int of_nose = 1;
uniform int of_mouth_style = 0;                      // 0 line, 1 lips, 2 smirk, 3 buck teeth
uniform int of_cheeks = 0;                           // 0 none, 1 blush, 2 freckles, 3 both, 4 eye black
uniform int of_beard = 0;                            // 0 none, 1 moustache, 2 goatee, 3 stubble, 4 big moustache
uniform vec4 of_shadow : source_color = vec4(0.0);     // eyeshadow, a = how much
uniform int of_mark = 0;                             // 1 by the eye, 2 by the lip, 3 gems, 4 little stars, 5 little hearts
uniform int of_glasses = 0;                          // 1 round, 2 square, 3 cat eye, 4 dark, 5 hearts
uniform vec3 of_frame : source_color = vec3(0.05);
uniform int of_paint = 0;                            // 1 whiskers, 2 stripes, 3 lightning, 4 mask, 5 cheek hearts, 6 star eye
uniform vec3 of_paint_col : source_color = vec3(1.0, 0.1, 0.5);
uniform ivec2 of_mood = ivec2(0, 0);                 // eyes and mouth, numbered as in led_face.gd
uniform float of_shut = 0.0;
uniform vec2 of_look = vec2(0.0);
uniform float of_clock = 0.0;

vec2 rot2(vec2 p, float a) { return mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p; }
float of_in(float d, float aa) { return smoothstep(aa, -aa, d); }
float of_seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float of_oval(vec2 p, vec2 r) { float k = length(p / r); return (k - 1.0) * min(r.x, r.y); }
float of_heart(vec2 p) {
	p = vec2(abs(p.x), p.y + 0.55);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0), b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}
float of_star(vec2 p, float r) {
	const vec2 k1 = vec2(0.809016994, -0.587785252), k2 = vec2(-0.809016994, -0.587785252);
	p.x = abs(p.x); p -= 2.0 * max(dot(k1, p), 0.0) * k1; p -= 2.0 * max(dot(k2, p), 0.0) * k2; p.x = abs(p.x); p.y -= r;
	vec2 ba = 0.5 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
void of_put(inout vec3 c, vec3 with, float how) { c = mix(c, with, clamp(how, 0.0, 1.0)); }

void of_draw_eye(inout vec3 c, vec2 q, float s, float aa) {
	// q: from the middle of the eye, x toward the ear. s: which side
	int k = of_mood.x;
	if (k == 12) { k = s > 0.0 ? 1 : 0; }             // a wink
	if (of_shadow.a > 0.0) {                           // eyeshadow: strongest at the lashes, fading to the brow
		vec2 e = vec2(of_eye.x, of_eye.y);
		float d = length((q - vec2(0.12 * e.x, e.y * 0.3)) / vec2(e.x * 1.42, e.y * 1.25 + 0.8));
		float on = smoothstep(1.0, 0.45, d) * smoothstep(-0.35 * e.y, 0.15 * e.y, q.y);
		of_put(c, mix(of_shadow.rgb, of_shadow.rgb * 1.5 + 0.12, smoothstep(0.3, 1.0, q.y / (e.y * 1.4))), on * of_shadow.a);
	}
	vec3 skin = c;
	vec3 ink = mix(of_hair * 0.3, vec3(0.012, 0.008, 0.012), 0.55);
	float a = of_eye2.x + (k == 7 ? 0.05 : 0.0) - (k == 8 ? 0.12 : 0.0);
	q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * q;
	float w = of_eye.x, h = of_eye.y * (k == 10 ? 1.12 : 1.0);
	float th = 0.34 + 0.5 * of_eye2.y;
	if (k == 1 || k == 6) {                            // closed: smiling or asleep
		float up = k == 1 ? 1.0 : -1.0;
		float y = up * (1.6 - 2.9 * (q.x * q.x) / (w * w)) - 0.4;
		float line = abs(q.y - y) / sqrt(1.0 + pow(5.8 * q.x / (w * w), 2.0)) - th * mix(1.0, 0.45, abs(q.x) / w);
		of_put(c, ink, of_in(max(line, abs(q.x) - w * 1.02), aa));
		return;
	}
	if (k == 2) {
		of_put(c, ink, of_in(min(of_seg(q, vec2(-w * 0.7, 0.0), vec2(w * 0.75, 2.4)), of_seg(q, vec2(-w * 0.7, 0.0), vec2(w * 0.75, -2.4))) - th * 0.85, aa));
		return;
	}
	if (k == 3) {
		of_put(c, ink, of_in(min(of_seg(q, vec2(-2.4), vec2(2.4)), of_seg(q, vec2(-2.4, 2.4), vec2(2.4, -2.4))) - th * 0.9, aa));
		return;
	}
	if (k == 4) {
		float z = (8.2 + 1.2 * pow(abs(sin(of_clock * 4.2)), 6.0)) * w / 4.0;
		float d = of_heart(q / z) * z;
		of_put(c, vec3(0.25, 0.0, 0.03), of_in(d - 0.35, aa));
		of_put(c, mix(vec3(0.85, 0.02, 0.12), vec3(1.0, 0.12, 0.3), smoothstep(-3.0, 3.0, q.y)), of_in(d, aa));
		of_put(c, vec3(1.0), of_in(of_oval(q - vec2(-1.7 * s, 1.6), vec2(0.9, 0.6)), aa) * 0.9);
		return;
	}
	if (k == 5) {
		float t = sin(of_clock * 2.6) * 0.28;
		float d = of_star(mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q, w * 1.35);
		of_put(c, vec3(0.3, 0.1, 0.0), of_in(d - 0.4, aa));
		of_put(c, mix(vec3(1.0, 0.42, 0.02), vec3(1.0, 0.8, 0.12), smoothstep(-3.0, 3.0, q.y)), of_in(d, aa));
		of_put(c, vec3(1.0), of_in(of_oval(q - vec2(-0.9 * s, 1.0), vec2(0.7, 0.5)), aa) * 0.85);
		return;
	}
	if (of_eye2.z > 1.5) {                             // two dots
		float hy = mix(h, 0.35, of_shut);
		of_put(c, ink, of_in(of_oval(q - of_look * 0.5 * vec2(s, 1.0), vec2(w, hy)), aa));
		of_put(c, vec3(1.0), of_in(length(q - of_look * 0.5 * vec2(s, 1.0) - vec2(-0.3 * w * s, h * 0.4)) - w * 0.27, aa) * (1.0 - of_shut));
		return;
	}
	// the lid comes down from the top
	float open = of_eye.z * (k == 7 ? 0.72 : (k == 8 ? 0.78 : 1.0)) + (k == 10 ? 0.12 : 0.0);
	float lid = mix(h * open, -h * 0.72, of_shut) - (0.12 * q.x * q.x / w) * (1.0 - of_shut) - (k == 7 ? 0.28 * (w * 0.5 - q.x) : 0.0) + (k == 8 ? 0.2 * (w * 0.4 - q.x) : 0.0);
	float shape = of_oval(q, vec2(w, h));
	float white = max(shape, q.y - lid);
	bool toon_eye = of_eye2.z > 0.5;
	// a soft shade round the eye, so it sits in the face
	of_put(c, skin * vec3(0.86, 0.72, 0.72), smoothstep(1.5, -0.3, shape) * 0.5);
	if (toon_eye) { of_put(c, ink, of_in(max(shape - 0.3, q.y - lid - 0.3), aa)); }
	float inside = of_in(white, aa);
	vec3 e = vec3(1.0, 0.99, 0.99) * mix(0.68, 1.0, smoothstep(0.2, h * 0.55, lid - q.y));
	if (k == 9) {                                      // dizzy
		float r = length(q);
		float swirl = abs(fract(r / 2.1 - atan(q.y, q.x) * s / TAU + of_clock * 1.3) - 0.5) * 2.0;
		e = mix(ink, e, smoothstep(0.42 - aa, 0.42 + aa, swirl));
	} else {
		vec2 at = q - vec2(of_look.x * s, of_look.y) * w * 0.22;
		float ir = of_eye.w * (k == 10 ? 0.74 : 1.0);
		if (toon_eye) {
			of_put(e, ink, of_in(length(at) - w * 0.42 * ir, aa));
			of_put(e, vec3(1.0), of_in(length(at - vec2(-0.15 * w * s, 0.16 * w)) - w * 0.11, aa));
		} else {
			vec2 r = vec2(w * 0.66, max(h * 0.74, w * 0.66)) * ir;
			float d = of_oval(at, r);
			float t = clamp((at.y + r.y) / (2.0 * r.y), 0.0, 1.0);
			vec3 col = mix(of_iris * 1.25 + vec3(0.1), of_iris * 0.32, smoothstep(0.15, 0.95, t));
			float ang = atan(at.y, at.x);
			col *= 0.92 + 0.12 * sin(ang * 22.0) * smoothstep(0.35, 0.9, length(at / r));
			of_put(e, of_iris * 0.12, of_in(d, aa));
			of_put(e, col, of_in(d + 0.32 * ir, aa));
			of_put(e, of_iris * 1.5 + vec3(0.2), of_in(of_oval(at - vec2(0.0, -r.y * 0.56), vec2(r.x * 0.62, r.y * 0.26)), aa * 2.0) * 0.55);
			of_put(e, of_iris * 0.05, of_in(of_oval(at - vec2(0.0, r.y * 0.06), r * vec2(0.42, 0.44)), aa));
			of_put(e, vec3(0.0), smoothstep(0.0, 1.5, 1.5 - (lid - q.y)) * 0.4);
			of_put(e, vec3(1.0), of_in(of_oval(at - vec2(-r.x * 0.36 * s, r.y * 0.42), r * vec2(0.34, 0.27)), aa));
			of_put(e, vec3(1.0), of_in(length(at - vec2(r.x * 0.38 * s, -r.y * 0.4)) - r.x * 0.14, aa) * 0.9);
		}
	}
	c = mix(c, e, inside);
	// upper lashes: a line that thickens toward the ear and flicks up
	float n = q.x / w;
	float edge = min(lid, h * sqrt(max(1.0 - n * n, 0.0)) * (q.y > -h * 0.9 ? 1.0 : 1.0));
	edge = mix(edge, lid, of_shut);
	float thick = th * mix(0.55, 1.25, smoothstep(-1.0, 1.0, n)) * smoothstep(1.12, 0.8, abs(n));
	of_put(c, ink, of_in(max(abs(q.y - edge - thick * 0.4) - thick, abs(n) - 1.06), aa));
	if (of_eye2.y > 0.35) {
		float y0 = min(lid, h * 0.42) * (1.0 - of_shut) + lid * of_shut;
		of_put(c, ink, of_in(of_seg(q, vec2(w * 0.86, y0), vec2(w * (1.0 + 0.3 * of_eye2.y), y0 + 1.3 * of_eye2.y)) - th * 0.62 * smoothstep(w * 1.36, w * 0.85, q.x), aa));
	}
	if (!toon_eye) {
		of_put(c, mix(skin * 0.45, ink, 0.4), of_in(max(abs(shape) - 0.13, max(q.y + h * 0.45, 0.1 - n)), aa) * 0.8 * (1.0 - of_shut));
		of_put(c, skin * vec3(0.66, 0.5, 0.48), of_in(max(abs(q.y - edge - thick - 1.0) - 0.12, abs(n - 0.05) - 0.72), aa) * 0.7);
	}
	if (k == 8 && s > 0.0) {                           // a tear
		float f = fract(of_clock * 0.5);
		vec2 t = q - vec2(1.0, -h - f * 6.0);
		of_put(c, vec3(0.5, 0.8, 1.0), of_in(length(t * vec2(1.0, t.y > 0.0 ? 0.55 : 1.0)) - 0.9, aa) * (1.0 - f) * 0.9);
	}
}

void of_draw_mouth(inout vec3 c, vec2 p, float aa) {
	int k = of_mood.y;
	vec3 skin = c;
	vec3 line = mix(skin * vec3(0.32, 0.16, 0.15), of_lips * 0.35, 0.5);
	vec3 lip = of_mouth_style == 1 ? of_lips : mix(skin, of_lips, 0.25);
	if (k == 1 || k == 2 || k == 7 || k == 4 && of_mouth_style == 9) {
		// open: a dark mouth with teeth and a tongue
		vec2 r = k == 2 ? vec2(1.7, 2.1) : vec2(4.7, k == 7 ? 1.2 + 2.6 * abs(sin(of_clock * 5.3) * cos(of_clock * 3.1)) : 3.9);
		float top = k == 2 ? 9.0 : 0.6 + 0.045 * p.x * p.x;
		float d = max(of_oval(p - vec2(0.0, 0.5), r), p.y - top);
		of_put(c, of_mouth_style == 1 ? lip : line, of_in(d - (of_mouth_style == 1 ? 0.75 : 0.32), aa));
		vec3 m = vec3(0.16, 0.02, 0.03);
		of_put(m, vec3(0.8, 0.24, 0.27), of_in(of_oval(p - vec2(0.0, 0.5 - r.y), vec2(r.x * 0.62, r.y * 0.62)), aa));
		if (k != 2) { of_put(m, vec3(0.95, 0.95, 0.93), of_in(top - 1.15 - p.y, aa)); }
		of_put(c, m, of_in(d, aa));
	} else {
		float y = 0.0, w = 3.6;
		if (k == 0 || k == 6) { y = 0.075 * p.x * p.x - 0.5; }
		if (k == 0 && of_mouth_style == 2) { y = 0.055 * p.x * p.x + 0.16 * p.x - 0.3; w = 3.9; }
		if (k == 6) { y = 0.75 - 1.5 * abs(sin(p.x * 0.85)); w = 3.7; }
		if (k == 4) { y = 0.7 * sin(p.x * 1.5 + of_clock * 5.0); w = 4.2; }
		if (k == 5) { y = 0.4 - 0.085 * p.x * p.x; }
		if (of_mouth_style == 1 && k != 6 && k != 4) {
			// lips: a bow on top, a fuller curve below
			float n = clamp(abs(p.x) / w, 0.0, 1.0);
			float up = (1.0 - n * n) * 0.95 - 0.32 * exp(-p.x * p.x * 2.2);
			float dn = sqrt(max(1.0 - n * n, 0.0)) * 1.35;
			of_put(c, lip, of_in(max(max(p.y - y - up, y - dn - p.y), abs(p.x) - w), aa));
			of_put(c, min(lip * 1.5 + 0.12, vec3(1.0)), of_in(of_oval(p - vec2(0.0, y - 0.62), vec2(1.3, 0.26)), aa * 2.0) * 0.55);
		}
		float t = 0.3 * smoothstep(1.05, 0.55, abs(p.x) / w) + 0.07;
		of_put(c, line, of_in(max(abs(p.y - y) - t, abs(p.x) - w), aa));
		if (of_mouth_style != 1) { of_put(c, skin * vec3(0.8, 0.64, 0.62), of_in(max(abs(p.y - y + 1.35) - 0.16, abs(p.x) - 1.2), aa * 2.0) * 0.6); }
		if (of_mouth_style == 3 && (k == 0 || k == 3)) {
			float d = max(abs(abs(p.x) - 0.72) - 0.68, abs(p.y - y + 0.85) - 0.8);
			of_put(c, line, of_in(d - 0.18, aa));
			of_put(c, vec3(0.96, 0.95, 0.9), of_in(d, aa));
		}
	}
}

vec3 own_face(vec3 skin, vec2 uv) {
	float aa = max(length(fwidth(uv)) * 0.55, 0.002);
	vec3 c = skin;
	float z = of_place.w;
	vec2 p = uv / z; aa /= z;
	float s = p.x < 0.0 ? -1.0 : 1.0;
	vec2 f = vec2(abs(p.x), p.y);
	vec3 ink = mix(of_hair * 0.55, vec3(0.02), 0.25);
	// cheeks
	if (of_cheeks == 1 || of_cheeks == 3) { of_put(c, skin * vec3(1.0, 0.55, 0.55) + vec3(0.06, 0.0, 0.01), smoothstep(1.0, 0.0, length((f - vec2(of_place.x + 2.4, of_place.y - 6.4)) / vec2(4.2, 2.6))) * 0.65); }
	if (of_cheeks >= 2 && of_cheeks <= 3) {
		const vec2 spot[7] = { vec2(4.6, -5.2), vec2(6.4, -5.9), vec2(8.1, -5.0), vec2(9.8, -5.8), vec2(5.6, -7.0), vec2(7.5, -7.3), vec2(2.7, -6.0) };
		for (int i = 0; i < 7; i++) { of_put(c, skin * vec3(0.62, 0.42, 0.34), of_in(length(f - spot[i] - vec2(0.0, of_place.y) + vec2(s * 0.25 * float(i % 2), 0.0)) - 0.3 - 0.08 * float(i % 3), aa * 1.5) * 0.7); }
	}
	if (of_cheeks == 4) { of_put(c, vec3(0.02), of_in(max(abs(f.y - of_place.y + of_eye.y + 1.9 - 0.12 * (f.x - 7.0)) - 0.95, abs(f.x - of_place.x) - 3.0), aa) * 0.9); }
	if (of_mood.x == 4 && of_cheeks != 1 && of_cheeks != 3) { of_put(c, skin * vec3(1.0, 0.55, 0.55), smoothstep(1.0, 0.0, length((f - vec2(of_place.x + 2.4, of_place.y - 6.4)) / vec2(4.2, 2.6))) * 0.6); }
	// face paint goes on before the eyes
	if (of_paint == 1) {
		for (int i = 0; i < 3; i++) { float y = of_place.y - 5.4 - 1.7 * float(i); of_put(c, of_paint_col, of_in(of_seg(f, vec2(7.6, y + 0.1 * float(1 - i)), vec2(14.2, y + 1.1 * float(1 - i))) - 0.34 * smoothstep(15.0, 9.0, f.x) - 0.06, aa)); }
	}
	if (of_paint == 2) {
		for (int i = 0; i < 2; i++) { vec2 o = f - vec2(9.3 + 1.9 * float(i), of_place.y - 6.3 - 0.5 * float(i)); of_put(c, of_paint_col, of_in(max(abs(o.x + o.y * 0.35) - 0.55, abs(o.y) - 1.9), aa)); }
	}
	if (of_paint == 3 && s > 0.0) {
		vec2 o = p - vec2(of_place.x, of_place.y);
		float up = max(max(abs(o.x - 0.32 * o.y + 0.9) - 2.0, o.y - 9.0), -o.y - 0.5);
		float dn = max(max(abs(o.x - 0.32 * o.y - 0.6) - 1.9 * smoothstep(-10.0, -1.0, o.y), o.y - 0.9), -o.y - 9.6);
		float d = min(up, dn);
		of_put(c, vec3(1.0), of_in(d - 0.55, aa)); of_put(c, of_paint_col, of_in(d, aa));
	}
	if (of_paint == 4) {
		vec2 o = f - vec2(of_place.x, of_place.y);
		float d = min(of_oval(rot2(o, -0.12), vec2(of_eye.x + 3.4, of_eye.y + 1.9)), max(abs(p.y - of_place.y + 0.3) - 1.9 - 0.06 * p.x * p.x, f.x - 5.0));
		of_put(c, of_paint_col * 0.3, of_in(d - 0.35, aa)); of_put(c, of_paint_col, of_in(d, aa));
	}
	if (of_paint == 5) { of_put(c, of_paint_col, of_in(of_heart((f - vec2(of_place.x + 2.6, of_place.y - 6.8)) / 4.0) * 4.0, aa)); }
	if (of_paint == 6 && s > 0.0) { vec2 o = p - vec2(of_place.x, of_place.y); float d = of_star(rot2(o, 0.18), of_eye.y + 5.0) - 0.5; of_put(c, of_paint_col * 0.35, of_in(d - 0.4, aa)); of_put(c, of_paint_col, of_in(d, aa)); }
	// nose
	vec2 n = p - vec2(0.0, of_place.y - 5.6);
	if (of_nose == 1) { of_put(c, skin * vec3(0.72, 0.52, 0.5), of_in(of_seg(n, vec2(-0.5, -0.2), vec2(0.45, -0.45)) - 0.2, aa) * 0.85); }
	if (of_nose == 2) { of_put(c, skin * vec3(0.7, 0.5, 0.47), of_in(max(abs(length(n - vec2(0.0, 0.3)) - 1.5) - 0.2, n.y + 0.2), aa) * 0.9); of_put(c, min(skin * 1.18, vec3(1.0)), of_in(length(n - vec2(-0.3, 0.4)) - 0.5, aa * 3.0) * 0.6); }
	if (of_nose == 3) { of_put(c, skin * vec3(0.78, 0.6, 0.56), of_in(max(max(n.x - 1.3 + 0.24 * (n.y + 1.0), -n.x - 0.05), max(n.y - 4.4, -n.y - 1.0)), aa * 2.0) * 0.55); of_put(c, skin * vec3(0.4, 0.22, 0.2), of_in(of_oval(vec2(abs(n.x) - 0.8, n.y + 1.1), vec2(0.42, 0.2)), aa) * 0.8); }
	// beard
	vec2 mp = p - vec2(0.0, of_place.z);
	if (of_beard == 3) { of_put(c, mix(skin * 0.62, of_hair, 0.25), smoothstep(-3.0, 1.0, length(p * vec2(0.95, 1.0) - vec2(0.0, 1.0)) - 10.5) * smoothstep(of_place.z + 5.5, of_place.z + 1.0, p.y + max(0.0, 4.0 - abs(p.x)) * 0.4) * 0.5 * smoothstep(17.0, 13.0, abs(p.x))); }
	if (of_beard == 2) { of_put(c, ink, of_in(max(of_oval(mp - vec2(0.0, -3.2), vec2(2.6, 2.6)), mp.y + 1.8), aa * 1.5)); }
	of_draw_mouth(c, mp, aa);
	if (of_beard == 1 || of_beard == 4) {
		float big = of_beard == 4 ? 1.55 : 1.0;
		vec2 b = vec2(abs(mp.x), mp.y - 2.0) / big;
		float d = max(b.y - 0.95 + 0.1 * b.x + 0.4 * exp(-b.x * b.x * 5.0), -b.y - 0.75 - 0.34 * b.x + (b.x * b.x) * 0.065 * 1.6);
		d = max(d, b.x - 4.6);
		float hairs = 0.85 + 0.25 * sin((b.x * 2.4 + b.y * 1.2) * 4.0);
		of_put(c, ink * hairs * 1.6, of_in(d, aa));
	}
	// eyes, then brows
	of_draw_eye(c, f - vec2(of_place.x, of_place.y), s, aa);
	if (of_brow.z > 0.5) {
		int k = of_mood.x;
		float lift = k == 10 || k == 1 || k == 5 || k == 4 ? 0.9 : (k == 7 || k == 2 ? -1.1 : 0.0);
		float ang = of_brow.w + (k == 7 || k == 2 ? 0.3 : (k == 8 || k == 3 || k == 9 ? -0.3 : 0.0));
		if (of_mood.x == 12 && s < 0.0) { lift = 1.0; }
		vec2 b = f - vec2(of_place.x + 0.2, of_place.y + of_eye.y + 2.3 + lift - of_shut * 0.35);
		float w = max(of_eye.x, 2.6) * 1.08;
		float y = ang * b.x - of_brow.y * (b.x * b.x) / (w * w) + of_brow.y * 0.4;
		float t = of_brow.x * mix(1.0, 0.35, smoothstep(-0.4, 1.0, b.x / w));
		of_put(c, ink, of_in(max(abs(b.y - y) - t, abs(b.x) - w), aa));
	}
	float under = of_place.y - of_eye.y - 1.5;
	if (of_mark == 1 && s > 0.0) { of_put(c, vec3(0.05, 0.02, 0.02), of_in(length(p - vec2(of_place.x + 2.6, under)) - 0.42, aa)); }
	if (of_mark == 2) { of_put(c, vec3(0.05, 0.02, 0.02), of_in(length(p - vec2(4.3, of_place.z + 1.7)) - 0.42, aa)); }
	if (of_mark == 3) {
		for (int i = 0; i < 3; i++) {
			vec2 o = f - vec2(of_place.x - 1.9 + 1.9 * float(i), under - 0.25 + 0.3 * abs(float(i) - 1.0));
			float d = (abs(o.x) * 1.25 + abs(o.y)) - (i == 1 ? 0.95 : 0.7);
			of_put(c, vec3(0.12, 0.3, 0.45), of_in(d - 0.18, aa));
			of_put(c, mix(vec3(0.45, 0.85, 1.0), vec3(1.0), step(0.0, o.x * o.y)), of_in(d, aa));
			of_put(c, vec3(1.0), pow(abs(sin(of_clock * 1.7 + float(i) * 2.1 + s)), 20.0) * of_in(min(max(abs(o.x) - 0.1, abs(o.y) - 1.6), max(abs(o.y) - 0.1, abs(o.x) - 1.6)), aa));
		}
	}
	if (of_mark == 4 || of_mark == 5) {
		const vec2 at[4] = { vec2(5.2, -5.6), vec2(7.3, -6.6), vec2(9.4, -5.4), vec2(11.0, -6.7) };
		for (int i = 0; i < 4; i++) { vec2 o = f - at[i] - vec2(0.0, of_place.y); float d = of_mark == 4 ? of_star(rot2(o, float(i) * 0.7), 0.95) : of_heart(o / 1.5) * 1.5; of_put(c, of_mark == 4 ? vec3(1.0, 0.62, 0.08) : vec3(0.95, 0.08, 0.3), of_in(d, aa)); }
	}
	if (of_glasses > 0) {
		vec2 o = f - vec2(max(of_place.x, 6.7), of_place.y - 0.2);
		float up = 0.9;                                // where the arm and bridge join
		float d;
		if (of_glasses == 1) { d = length(o) - 5.7; }
		else if (of_glasses == 3) { vec2 k = vec2(o.x, o.y - 0.3 * max(o.x + 1.0, 0.0)); vec2 q = abs(k) - vec2(5.7, 3.9) + 2.4; d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 2.4; up = 2.2; }
		else if (of_glasses == 5) { d = of_heart((o - vec2(0.0, 0.2)) / 11.2) * 11.2; up = 2.4; }
		else { vec2 q = abs(o) - vec2(5.8, 4.3) + 1.7; d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 1.7; }
		float lens = of_in(d, aa);
		float dark = of_glasses == 4 ? 0.93 : (of_glasses == 5 ? 0.72 : 0.06);
		of_put(c, of_glasses == 4 ? mix(vec3(0.01), vec3(0.1, 0.07, 0.16), smoothstep(-4.0, 4.0, o.y)) : (of_glasses == 5 ? of_frame * 0.85 : vec3(0.75, 0.9, 1.0)), lens * dark);
		float glare = smoothstep(0.9, 0.7, abs(o.x * s + o.y * 0.75 - 1.6)) + smoothstep(0.35, 0.15, abs(o.x * s + o.y * 0.75 - 3.6));
		of_put(c, vec3(1.0), lens * glare * 0.3);
		float th = 0.5;
		float fr = abs(d) - th;
		fr = min(fr, max(abs(o.y - up + 0.05 * f.x * f.x) - 0.42, max(-d, f.x - 3.0)));
		fr = min(fr, max(max(abs(o.y - up) - 0.45, -d), -o.x));
		of_put(c, of_frame * 0.25, of_in(fr - 0.22, aa)); of_put(c, of_frame, of_in(fr, aa));
		of_put(c, min(of_frame * 1.6 + 0.2, vec3(1.0)), of_in(max(abs(d) - 0.14, 1.0 - o.y), aa) * 0.5);
	}
	return c;
}
