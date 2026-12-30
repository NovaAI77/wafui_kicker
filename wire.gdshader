shader_type spatial;
// Chicken wire: thin six-sided mesh, laid out in world space, fading to a haze far away.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(0.62, 0.64, 0.62);
uniform float cell = 0.085;
uniform float near = 0.0;        // 1 = melts away right in front of the camera
uniform vec3 hit_at = vec3(0.0);  // where the ball struck it, how long ago and how hard
uniform float hit_t = 99.0;
uniform float hit_big = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = distance(wp, hit_at);
	VERTEX += NORMAL * sin(hit_t * 34.0 - d * 7.0) * exp(-hit_t * 3.6 - d * 1.3) * 0.16 * hit_big * step(hit_t, 3.0);
}
float hexd(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
void fragment() {
	vec2 p = (abs(wn.y) > 0.7 ? wp.xz : (abs(wn.x) > 0.7 ? wp.zy : wp.xy)) / cell;
	vec2 r = vec2(1.0, 1.7320508);
	vec2 a = mod(p, r) - r * 0.5;
	vec2 b = mod(p - r * 0.5, r) - r * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	float d = 0.5 - hexd(g);
	float px = fwidth(p.x) + fwidth(p.y);
	float line = 1.0 - smoothstep(0.03, 0.03 + max(px, 0.02), d);
	ALBEDO = col;
	METALLIC = 0.4;
	ROUGHNESS = 0.5;
	ALPHA = mix(line, 0.16, smoothstep(0.35, 1.0, px)) * 0.8 * mix(1.0, smoothstep(0.5, 1.8, length(VERTEX)), near);
}
