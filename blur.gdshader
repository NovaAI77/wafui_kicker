shader_type spatial;
// Background softening (bokeh and dimming around the lane) and motion blur over the finished picture. The hall smears along the way it is moving; the ball and the player stay
// sharp; on a hard kick her shin and boot smear back along the swing they just made.
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 drift = vec3(0.0);        // metres the world slides past during one exposure
uniform vec4 ball = vec4(0.0);         // centre and radius
uniform vec4 body = vec4(0.0);         // her hips, and how wide she is (0 = not there)
uniform float soft = 0.0;              // background blur radius in pixels at 1080p
uniform float dim = 0.0;               // how much darker the background gets
uniform float leg = 0.0;               // strength of the leg smear
uniform vec3 knee;
uniform vec3 toe;
uniform vec4 swing[12];                // earlier knee.xy / toe.xy on screen, newest first; [0] is now

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

vec3 spot(vec2 uv, mat4 ip, mat4 iv) {
	vec4 v = ip * vec4(uv * 2.0 - 1.0, textureLod(dep, uv, 0.0).r, 1.0);
	return (iv * vec4(v.xyz / v.w, 1.0)).xyz;
}

float keep(vec3 w) {
	float k = ball.w > 0.0 ? 1.0 - smoothstep(ball.w * 1.12, ball.w * 1.5, distance(w, ball.xyz)) : 0.0;
	if (body.w > 0.0) {
		float side = distance(w.xz, body.xz);
		k = max(k, (1.0 - smoothstep(body.w, body.w * 1.3, side)) * step(0.045, w.y));
	}
	return k;
}

// how much a point belongs to the background: 0 on the lane, the ball and the player, 1 out on the walls
float back(vec3 w, vec3 eye) {
	float b = smoothstep(1.15, 3.2, abs(w.x));
	b = max(b, smoothstep(0.85, 2.5, w.y));
	b = max(b, smoothstep(5.2, 7.4, w.z));
	b = max(b, 0.75 * step(w.z, -17.0) * smoothstep(0.62, 0.85, w.y));
	b = max(b, smoothstep(28.0, 45.0, distance(w, eye)));
	if (body.w > 0.0) { b *= smoothstep(body.w * 1.15, body.w * 1.5, distance(w.xz, body.xz)); }
	if (ball.w > 0.0) { b *= smoothstep(ball.w * 1.15, ball.w * 1.5, distance(w, ball.xyz)); }
	return b;
}

// the name of the game stays readable
float on_sign(vec3 w) {
	return step(w.z, -17.0) * step(-21.0, w.z) * step(abs(w.x), 3.7) * step(2.4, w.y) * step(w.y, 4.3);
}

float on_leg(vec3 w) {
	vec3 d = toe - knee;
	float t = clamp(dot(w - knee, d) / dot(d, d), 0.0, 1.12);
	return (1.0 - smoothstep(0.1, 0.135, distance(w, knee + d * t))) * step(0.012, w.y);
}

vec2 cdiv(vec2 a, vec2 b) { return vec2(a.x * b.x + a.y * b.y, a.y * b.x - a.x * b.y) / max(dot(b, b), 1e-9); }
vec2 cmul(vec2 a, vec2 b) { return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = textureLod(scr, uv, 0.0).rgb;
	vec3 col = base;
	vec3 w0 = spot(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float bg = (soft > 0.0 || dim > 0.0) ? back(w0, eye) : 0.0;
	float calm = mix(1.0, 0.22, on_sign(w0));
	if (soft > 0.0 && bg > 0.02) {
		// a round lens blur: 40 taps on a spiral, bright spots spread into soft discs
		vec2 px = soft * bg * calm * VIEWPORT_SIZE.y / 1080.0 / VIEWPORT_SIZE;
		vec3 sum = base * 0.6;
		float ws = 0.6;
		for (int i = 0; i < 40; i++) {
			float a = float(i) * 2.39996;
			vec2 u = clamp(uv + vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 40.0) * px, vec2(0.001), vec2(0.999));
			vec3 c = textureLod(scr, u, 0.0).rgb;
			float f = smoothstep(0.0, 0.3, back(spot(u, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX), eye));
			f *= 1.0 + 2.5 * smoothstep(0.55, 1.3, max(c.r, max(c.g, c.b)));
			sum += c * f;
			ws += f;
		}
		base = sum / ws;
		col = base;
	}
	if (dot(drift, drift) > 1e-7) {
		float k0 = keep(w0);
		if (k0 < 0.99) {
			vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w0 + drift, 1.0);
			vec4 c2 = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w0 - drift, 1.0);
			vec2 d = vec2(0.0);
			if (c.w > 0.05 && c2.w > 0.05) { d = (c.xy / c.w - c2.xy / c2.w) * 0.25; }
			d *= min(1.0, 0.09 / max(length(d), 1e-6));
			float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
			vec3 sum = base * 0.02;
			float ws = 0.02;
			for (int i = 0; i < 14; i++) {
				vec2 u = clamp(uv + d * ((float(i) + 0.5 + n * 0.8) / 14.0 - 0.5), vec2(0.001), vec2(0.999));
				float f = 1.0 - keep(spot(u, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX));
				sum += textureLod(scr, u, 0.0).rgb * f;
				ws += f;
			}
			col = mix(sum / ws, base, k0);
		}
	}
	float down = bg * dim * mix(1.0, 0.35, on_sign(w0));
	col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))), down * 0.6) * (1.0 - down);
	if (leg > 0.0) {
		vec2 asp = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		vec2 p = uv * asp;
		vec2 now = (swing[0].zw - swing[0].xy) * asp;
		float self = on_leg(w0);
		vec3 sum = vec3(0.0);
		float ws = 0.0;
		float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < 22; i++) {
			// where on her leg would this pixel be if the leg were still where it was a moment ago?
			float t = (float(i) + n) * 0.5;
			int a = int(t);
			vec4 s = mix(swing[a], swing[min(a + 1, 11)], fract(t));
			vec2 q = (cmul(cdiv(p - s.xy * asp, (s.zw - s.xy) * asp), now) + swing[0].xy * asp) / asp;
			if (q.x <= 0.0 || q.y <= 0.0 || q.x >= 1.0 || q.y >= 1.0) { continue; }
			float m = on_leg(spot(q, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX)) * (1.0 - t / 12.5);
			sum += textureLod(scr, q, 0.0).rgb * m;
			ws += m;
		}
		if (ws > 0.01) {
			float a = clamp(ws * 0.3, 0.0, 0.88) * leg;
			col = mix(col, sum / ws, a * mix(1.0, 0.45, self));
		}
	}
	ALBEDO = col;
}
