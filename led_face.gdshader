shader_type spatial;
// A face made of small round lights behind black glass. UV counts lights: 0,0 is the middle, 32 across.
render_mode cull_back, depth_draw_opaque, specular_disabled;

uniform vec3 main_col : source_color = vec3(0.3, 0.8, 1.0);
uniform vec3 love_col : source_color = vec3(1.0, 0.2, 0.55);
uniform vec3 gold_col : source_color = vec3(1.0, 0.72, 0.15);
uniform float power = 2.3;                  // how bright the lights are
uniform float dot_size = 0.40;              // 0.5 = lights touching each other
uniform ivec4 from_face = ivec4(0, 0, 0, 0);  // left eye, right eye, mouth, cheeks
uniform ivec4 to_face = ivec4(0, 0, 0, 0);
uniform float turn = 1.0;                   // 0 = from_face, 1 = to_face
uniform float blink = 0.0;
uniform vec2 look = vec2(0.0);
uniform float clock = 0.0;
uniform sampler2D words : filter_nearest, repeat_disable;   // scrolling text
uniform float words_at = 0.0;
uniform sampler2D art_a : source_color, filter_nearest, repeat_disable, hint_default_black;   // your own 32 x 32 faces
uniform sampler2D art_b : source_color, filter_nearest, repeat_disable, hint_default_black;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float lit(float d) { return smoothstep(0.55, -0.35, d); }

float heart(vec2 p) {
	p = vec2(abs(p.x), p.y + 0.55);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0), b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

float star(vec2 p, float r) {
	const vec2 k1 = vec2(0.809016994, -0.587785252), k2 = vec2(-0.809016994, -0.587785252);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.5 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

// p: from the middle of the eye, x pointing out toward the ear. s: which side
vec4 eye(int k, vec2 p, float s) {
	vec3 c = main_col;
	float b = 0.0;
	vec2 l = p - vec2(look.x * s, look.y);
	if (k == 0 || k == 7 || k == 8) {
		float hy = mix(5.4, 0.6, blink);
		float d = box(l, vec2(3.4, hy), min(3.3, hy));
		if (k == 7) { d = max(d, (l.y - 1.3 - 0.55 * l.x) / 1.14); }
		if (k == 8) { d = max(d, (l.y - 1.7 + 0.55 * l.x) / 1.14); }
		b = lit(d);
		b *= mix(0.5, 1.0, smoothstep(-5.0, 1.5, l.y));
		// two dark sparkles, on the same side in both eyes
		vec2 h = vec2(l.x * s, l.y - (k == 0 ? 0.0 : -2.2));
		b *= 1.0 - (1.0 - blink) * max(lit(length(h - vec2(-1.1, 2.3)) - 1.15), k == 0 ? lit(length(h - vec2(1.1, -1.6)) - 0.45) : 0.0);
		if (k == 8 && s > 0.0) {                    // a tear
			float f = fract(clock * 0.55);
			float t = lit(length((p - vec2(1.2, -5.5 - f * 7.0)) * vec2(1.0, 0.7)) - 0.95) * (1.0 - f);
			b = max(b, t);
		}
	} else if (k == 1) {
		b = lit(max(abs(length(p + vec2(0.0, 2.0)) - 3.7) - 0.95, -1.4 - p.y));
	} else if (k == 2) {
		b = lit(min(seg(p, vec2(-2.4, 0.0), vec2(2.6, 3.0)), seg(p, vec2(-2.4, 0.0), vec2(2.6, -3.0))) - 0.8);
	} else if (k == 3) {
		b = lit(min(seg(p, vec2(-2.7, -2.7), vec2(2.7, 2.7)), seg(p, vec2(-2.7, 2.7), vec2(2.7, -2.7))) - 0.8);
	} else if (k == 4) {
		float z = 7.6 + 1.1 * pow(abs(sin(clock * 4.2)), 6.0);
		b = lit(heart(p / z) * z);
		c = love_col;
	} else if (k == 5) {
		float a = sin(clock * 2.6) * 0.28;
		b = lit(star(mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p, 5.3 + 0.4 * sin(clock * 9.0)));
		c = gold_col;
	} else if (k == 6) {
		b = lit(max(abs(length(p - vec2(0.0, 2.4)) - 3.7) - 0.8, p.y - 1.1));
	} else if (k == 9) {
		float r = length(p);
		float w = abs(fract(r / 2.7 - atan(p.y, p.x) * s / TAU + clock * 1.3) - 0.5) * 2.0;
		b = smoothstep(0.62, 0.3, w) * lit(r - 5.0);
		c = vec3(0.42, 0.12, 1.0);
	} else if (k == 10) {
		b = max(lit(abs(length(p) - 4.3) - 0.65), lit(length(l) - 1.9));
	}
	return vec4(c, b);
}

vec4 mouth(int k, vec2 p) {
	vec3 c = main_col;
	float b = 0.0;
	if (k == 0) { b = lit(max(abs(length(p - vec2(0.0, 3.2)) - 4.8) - 0.7, p.y + 0.1)); }
	else if (k == 1) {
		b = lit(max(length((p - vec2(0.0, 1.8)) * vec2(0.92, 1.0)) - 4.7, p.y - 1.8));
		c = mix(love_col, main_col, smoothstep(-2.2, -0.8, p.y));
	}
	else if (k == 2) { b = lit(abs(length(p) - 1.9) - 0.7); }
	else if (k == 3) { b = lit(seg(p, vec2(-3.0, 0.0), vec2(3.0, 0.0)) - 0.7); }
	else if (k == 4) { b = lit(max(abs(p.y - 1.3 * sin(p.x * 1.15 + clock * 5.0)) * 0.72 - 0.6, abs(p.x) - 5.5)); }
	else if (k == 5) { b = lit(max(abs(length(p + vec2(0.0, 4.4)) - 4.8) - 0.7, 0.4 - p.y - 1.2)); }
	else if (k == 6) { b = lit(max(abs(length(vec2(abs(p.x) - 1.9, p.y - 0.9)) - 1.9) - 0.6, p.y - 0.9)); }
	else if (k == 7) {                               // music bars
		float n = floor((p.x + 9.0) / 2.0);
		float h = 0.8 + 6.2 * abs(sin(clock * (3.1 + hash(vec2(n, 1.0)) * 4.0) + n * 2.1)) * (0.45 + 0.55 * cos((n - 4.0) * 0.32));
		b = step(0.0, p.x + 9.0) * step(p.x, 9.0) * step(p.y + 4.0, h) * step(-4.0, p.y);
		float up = clamp((p.y + 4.0) / 6.0, 0.0, 1.0);
		c = up < 0.5 ? mix(main_col, vec3(0.42, 0.16, 1.0), up * 2.0) : mix(vec3(0.42, 0.16, 1.0), love_col, up * 2.0 - 1.0);
	}
	return vec4(c, b);
}

vec4 lamp(ivec4 f, vec2 p, sampler2D art) {
	if (f.x == 20) {                                 // words: one pixel of the text is two lights
		ivec2 at = ivec2(int(floor((p.x + words_at) * 0.5)), int(floor((7.0 - p.y) * 0.5)));
		ivec2 sz = textureSize(words, 0);
		if (at.x < 0 || at.y < 0 || at.x >= sz.x || at.y >= sz.y) { return vec4(0.0); }
		return vec4(mix(main_col, vec3(1.0), 0.15), texelFetch(words, at, 0).r);
	}
	if (f.x == 21) {                                 // a picture of your own
		vec4 t = texture(art, vec2(p.x + 16.0, 16.0 - p.y) / 32.0);
		return vec4(t.rgb, t.a * step(max(abs(p.x), abs(p.y)), 16.0) * step(0.02, max(t.r, max(t.g, t.b))));
	}
	float s = p.x < 0.0 ? -1.0 : 1.0;
	vec4 a = eye(s < 0.0 ? f.x : f.y, vec2(abs(p.x) - 6.6, p.y - 3.6), s);
	vec4 b = mouth(f.z, p - vec2(0.0, -7.6));
	vec4 o = b.a > a.a ? b : a;
	if (f.w == 1) {
		vec2 q = vec2(abs(p.x) - 10.4, p.y + 3.6);
		float r = lit(length(q * vec2(0.8, 1.25)) - 1.7) * 0.6;
		if (r > o.a) { o = vec4(love_col, r); }
	}
	return o;
}

void fragment() {
	vec2 cell = floor(UV) + 0.5;
	vec2 in_cell = UV - cell;
	float px = max(length(fwidth(UV)), 0.0001);
	float far = smoothstep(0.35, 0.9, px);            // too small to see single lights: an even glow instead
	// the lights change over one by one, sparkling as they go
	float when = hash(cell) * 0.45 + (0.5 - cell.y / 40.0) * 0.4;
	float went = step(when, turn * 0.92);
	vec4 l = went > 0.5 ? lamp(to_face, cell, art_b) : lamp(from_face, cell, art_a);
	float spark = smoothstep(0.1, 0.0, abs(turn * 0.92 - when)) * step(turn, 0.999) * step(0.001, turn);
	l.rgb = mix(main_col, l.rgb, step(0.01, l.a));
	l.a = max(l.a, spark * 0.55);
	float r = length(in_cell);
	float dt = smoothstep(dot_size + px * 0.7, dot_size - px * 0.7 - 0.04, r);
	dt = mix(dt, 0.55, far);
	float halo = exp(-r * r * 5.0) * 0.16;
	float flick = 0.97 + 0.03 * sin(clock * 47.0 + cell.y * 1.7);
	vec3 hot = mix(l.rgb, vec3(1.0), 0.16 * smoothstep(0.3, 0.0, r) * (1.0 - far));
	EMISSION = hot * l.a * (dt + halo) * power * flick + main_col * dt * 0.012;
	ALBEDO = vec3(0.006) + vec3(0.008) * dt;
	ROUGHNESS = 0.2;
	SPECULAR = 0.12;                              // dark glass: only a hint of the room, never a lamp across an eye
}
