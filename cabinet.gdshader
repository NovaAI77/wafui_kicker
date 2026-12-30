shader_type spatial;
// Arcade cabinet side art: sunburst, halftone and a big star, in the machine's own colours.
render_mode specular_disabled, cull_disabled;
uniform vec3 a : source_color = vec3(0.98, 0.25, 0.55);
uniform vec3 b : source_color = vec3(0.25, 0.1, 0.55);
uniform vec3 c : source_color = vec3(1.0, 0.85, 0.3);
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.zy - vec2(-0.02, 0.62);
	float ang = atan(p.y, p.x);
	float r = length(p);
	float ray = sin(ang * 14.0);
	float er = fwidth(ang * 14.0) + 0.05;
	vec3 col = mix(b, mix(b, a, 0.55), smoothstep(-er, er, ray));
	col = mix(col, a, smoothstep(0.95, 1.6, lp.y));
	vec2 g = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * lp.zy / 0.045;
	float d = length(fract(g) - 0.5);
	float rad = 0.5 * smoothstep(0.55, 0.0, lp.y);
	float eg = fwidth(g.x) + fwidth(g.y) + 0.02;
	col = mix(col, a, 1.0 - smoothstep(rad - eg, rad + eg, d));
	float sg = 6.28318 / 5.0;
	float an = atan(p.x, p.y);
	float t = abs(mod(an + sg * 0.5, sg) - sg * 0.5);
	// straight-edged five-pointed star
	vec2 q = vec2(cos(t), sin(t)) * r;
	vec2 p0 = vec2(0.27, 0.0);
	vec2 p1 = vec2(cos(sg * 0.5), sin(sg * 0.5)) * 0.115;
	vec2 e = p1 - p0;
	float sd = ((q - p0).x * e.y - (q - p0).y * e.x) / length(e);
	float es = fwidth(sd) + 0.001;
	col = mix(col, vec3(0.08, 0.02, 0.2), 1.0 - smoothstep(-es, es, sd - 0.022));
	col = mix(col, c, 1.0 - smoothstep(-es, es, sd));
	col = mix(col, mix(c, vec3(1.0), 0.65), 1.0 - smoothstep(-es, es, sd + 0.04));
	ALBEDO = col;
	EMISSION = col * 0.2;
	ROUGHNESS = 0.8;
}
