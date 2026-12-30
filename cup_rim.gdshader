shader_type spatial;
// The rim of a skee-ball cup: glossy enamel with a ring of bulbs set into the top. UV.x runs round it, UV.y over it.
render_mode specular_schlick_ggx;
uniform vec3 col : source_color = vec3(1.0, 0.3, 0.2);
uniform float bulbs = 24.0;
uniform float around = 2.0;      // metres round the rim
uniform float hit = 99.0;        // seconds since a ball went in
uniform float power = 1.0;       // the 100s put on more of a show
void fragment() {
	float n = UV.x * bulbs;
	vec2 d = vec2((fract(n) - 0.5) * around / bulbs, (UV.y - 0.5) * 0.226);
	float r = length(d);
	float px = fwidth(UV.y) * 0.226 + 0.0008;
	float bulb = 1.0 - smoothstep(0.0165, 0.0165 + px, r);
	float seat = 1.0 - smoothstep(0.022, 0.022 + px, r);
	float id = floor(n) / bulbs;
	// resting: every other bulb, swapping gently
	float rest = 0.3 + 0.55 * smoothstep(0.35, 0.65, abs(fract(TIME * 0.45 + mod(floor(n), 2.0) * 0.5) * 2.0 - 1.0));
	// a hit: two comets chase each other round, then the whole ring flashes
	float live = 1.0 - smoothstep(1.1, 1.9, hit);
	float head = hit * 2.1;
	float tail = max(exp(-fract(head - id) * 5.5), exp(-fract(head + 0.5 - id) * 5.5));
	float all = (0.5 + 0.5 * sin(hit * 38.0)) * smoothstep(0.65, 0.8, hit);
	float lit = mix(rest, max(tail * 3.4, all * 2.6) * power, live);
	float pop = exp(-hit * 7.0);
	vec3 base = col * mix(0.5, 1.0, smoothstep(1.0, 0.62, UV.y)) * mix(0.55, 1.0, smoothstep(0.0, 0.3, UV.y));
	// a thin cream pinstripe on the outside
	float stripe = 1.0 - smoothstep(0.012, 0.012 + fwidth(UV.y), abs(UV.y - 0.84));
	base = mix(base, vec3(1.0, 0.93, 0.78), stripe);
	ALBEDO = mix(mix(base, vec3(0.03, 0.02, 0.015), seat), vec3(1.0, 0.9, 0.7), bulb);
	EMISSION = bulb * mix(vec3(1.0, 0.78, 0.42), mix(col, vec3(1.0, 0.95, 0.8), 0.55), live) * lit * 1.5 + col * (1.0 - seat) * (0.1 + pop * 1.6);
	ROUGHNESS = mix(0.2, 0.5, seat);
	SPECULAR = 0.6;
	CLEARCOAT = 0.6 * (1.0 - seat);
	CLEARCOAT_ROUGHNESS = 0.08;
}
