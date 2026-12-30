shader_type spatial;
// Realistic (PBR) character look: uses the model's own roughness / metal maps, soft skin-friendly lighting.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float fill = 0.08;            // tiny self-lit floor so faces never go black in the dark alley
uniform float rough_min = 0.32;

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 base = texture(albedo_tex, UV).rgb;
	ALBEDO = base;
	ROUGHNESS = clamp(texture(rough_tex, UV).r, rough_min, 1.0);
	METALLIC = texture(metal_tex, UV).r;
	SPECULAR = 0.42;
	RIM = 0.18;
	RIM_TINT = 0.6;
	EMISSION = base * fill;
}
