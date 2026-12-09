shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 core_glass_color : source_color = vec4(0.014, 0.018, 0.022, 1.0);
uniform vec4 ar_coating_green : source_color = vec4(0.04, 0.24, 0.16, 1.0);
uniform vec4 ar_coating_magenta : source_color = vec4(0.20, 0.06, 0.22, 1.0);
uniform float fresnel_power : hint_range(1.5, 6.0) = 3.2;
uniform float coating_strength : hint_range(0.05, 1.2) = 0.55;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, fresnel_power);
	float irid = clamp(UV.x * 0.65 + UV.y * 0.35, 0.0, 1.0);
	vec3 coating = mix(ar_coating_green.rgb, ar_coating_magenta.rgb, fresnel * 0.75 + irid * 0.25);

	ALBEDO = mix(core_glass_color.rgb, coating, clamp(fresnel * coating_strength, 0.0, 0.85));
	METALLIC = 0.22;
	ROUGHNESS = 0.045;
	SPECULAR = 0.92;
}
