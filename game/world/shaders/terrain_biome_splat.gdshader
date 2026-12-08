shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 color_ground : source_color = vec4(0.16, 0.21, 0.14, 1.0);
uniform vec4 color_rock : source_color = vec4(0.24, 0.25, 0.26, 1.0);
uniform vec4 color_peak : source_color = vec4(0.68, 0.72, 0.76, 1.0);
uniform float cliff_slope_threshold = 0.72;
uniform float peak_elevation_m = 12.5;
uniform float roughness_ground = 0.90;
uniform float roughness_rock = 0.84;

uniform float use_pbr_textures = 0.0;
uniform float uv_world_scale = 0.22;
uniform sampler2D tex_ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_ground_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_peak_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_peak_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_peak_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope_y = clamp(v_world_normal.y, 0.0, 1.0);
	float rock_w = smoothstep(cliff_slope_threshold + 0.08, cliff_slope_threshold - 0.16, slope_y);
	float peak_w = smoothstep(peak_elevation_m - 1.5, peak_elevation_m + 3.5, v_world_pos.y) * (1.0 - rock_w * 0.55);
	float ground_w = max(1.0 - rock_w - peak_w, 0.0);
	float total_w = max(ground_w + rock_w + peak_w, 0.001);
	float gw = ground_w / total_w;
	float rw = rock_w / total_w;
	float pw = peak_w / total_w;

	float n_detail = (hash21(floor(v_world_pos.xz * 2.5)) - 0.5) * 0.045;
	vec3 proc_albedo = color_ground.rgb * gw + color_rock.rgb * rw + color_peak.rgb * pw + vec3(n_detail);
	float proc_rough = mix(roughness_ground, roughness_rock, rw);

	vec2 tiled_uv = v_world_pos.xz * uv_world_scale;
	vec3 alb_g = texture(tex_ground_albedo, tiled_uv).rgb;
	vec3 alb_r = texture(tex_rock_albedo, tiled_uv).rgb;
	vec3 alb_p = texture(tex_peak_albedo, tiled_uv).rgb;
	vec3 pbr_albedo = alb_g * gw + alb_r * rw + alb_p * pw;

	vec3 orm_g = texture(tex_ground_orm, tiled_uv).rgb;
	vec3 orm_r = texture(tex_rock_orm, tiled_uv).rgb;
	vec3 orm_p = texture(tex_peak_orm, tiled_uv).rgb;
	vec3 pbr_orm = orm_g * gw + orm_r * rw + orm_p * pw;

	vec3 nrm_g = texture(tex_ground_normal, tiled_uv).xyz;
	vec3 nrm_r = texture(tex_rock_normal, tiled_uv).xyz;
	vec3 nrm_p = texture(tex_peak_normal, tiled_uv).xyz;
	vec3 pbr_nrm = nrm_g * gw + nrm_r * rw + nrm_p * pw;

	ALBEDO = clamp(mix(proc_albedo, pbr_albedo, use_pbr_textures), vec3(0.025), vec3(0.86));
	AO = mix(1.0, pbr_orm.r, use_pbr_textures);
	ROUGHNESS = mix(proc_rough, pbr_orm.g, use_pbr_textures);
	METALLIC = mix(0.0, pbr_orm.b, use_pbr_textures);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), pbr_nrm, use_pbr_textures);
	NORMAL_MAP_DEPTH = use_pbr_textures * 0.85;
}
