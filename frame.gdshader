shader_type spatial;
// Picture frame: crossfades between two images, each cropped to fill the frame.
render_mode unshaded;

uniform sampler2D tex_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_b : source_color, filter_linear_mipmap, repeat_disable;
uniform float aspect_a = 1.0;
uniform float aspect_b = 1.0;
uniform float frame_aspect = 0.75;
uniform float mix_t = 0.0;
uniform float energy = 1.0;

vec2 cover(vec2 uv, float img_aspect) {
	float r = img_aspect / frame_aspect;
	vec2 s = r > 1.0 ? vec2(1.0 / r, 1.0) : vec2(1.0, r);
	return (uv - 0.5) * s + 0.5;
}

void fragment() {
	vec3 a = texture(tex_a, cover(UV, aspect_a)).rgb;
	vec3 b = texture(tex_b, cover(UV, aspect_b)).rgb;
	vec3 c = mix(a, b, smoothstep(0.0, 1.0, mix_t));
	// soft vignette so it sits in the frame
	vec2 v = UV - 0.5;
	c *= 1.0 - dot(v, v) * 0.35;
	ALBEDO = c * energy;
}
