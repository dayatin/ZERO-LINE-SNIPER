shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 color_ground : source_color = vec4(0.16, 0.21, 0.14, 1.0);
uniform vec4 color_rock : source_color = vec4(0.24, 0.25, 0.26, 1.0);
uniform vec4 color_peak : source_color = vec4(0.68, 0.72, 0.76, 1.0);
uniform float cliff_slope_threshold = 0.788; // cos(38 deg) steep cliff wall onset
uniform float peak_elevation_m = 12.5;
uniform float roughness_ground = 0.90;
uniform float roughness_rock = 0.84;

uniform float use_pbr_textures = 0.0;
uniform float uv_world_scale = 0.22;
uniform float water_level_y = -999.0;
uniform float wetness_01 = 0.0;
uniform float snow_cover_01 = 0.0;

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

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 3-vertex simplex rotated UV blending (C2-continuous weights -> strictly zero tile seams)
vec2 hash_dir_uv(vec2 uv, vec2 cell, out float angle) {
	float h = hash21(cell);
	angle = h * 6.2831853;
	float s = sin(angle);
	float c = cos(angle);
	vec2 off = vec2(hash21(cell + 17.3), hash21(cell + 39.7));
	return vec2(c * uv.x - s * uv.y, s * uv.x + c * uv.y) + off;
}

void sample_stochastic_layer(
	sampler2D tex_a,
	sampler2D tex_o,
	sampler2D tex_n,
	vec2 uv,
	out vec3 out_alb,
	out vec3 out_orm,
	out vec3 out_nrm
) {
	vec2 scaled = uv * 0.48;
	// Skew square UV into equilateral triangle simplex lattice
	vec2 p = vec2(scaled.x + scaled.y * 0.57735027, scaled.y * 1.15470054);
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 v0 = i;
	vec2 v1 = i + (f.x > f.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	vec2 v2 = i + vec2(1.0, 1.0);

	// Distance vectors in unskewed Euclidean space for C2 radial falloff
	vec2 u0 = vec2(v0.x - v0.y * 0.5, v0.y * 0.8660254);
	vec2 u1 = vec2(v1.x - v1.y * 0.5, v1.y * 0.8660254);
	vec2 u2 = vec2(v2.x - v2.y * 0.5, v2.y * 0.8660254);

	float w0 = max(0.0, 0.55 - dot(scaled - u0, scaled - u0));
	float w1 = max(0.0, 0.55 - dot(scaled - u1, scaled - u1));
	float w2 = max(0.0, 0.55 - dot(scaled - u2, scaled - u2));
	w0 = w0 * w0 * w0;
	w1 = w1 * w1 * w1;
	w2 = w2 * w2 * w2;
	float w_sum = max(w0 + w1 + w2, 0.0001);
	w0 /= w_sum; w1 /= w_sum; w2 /= w_sum;

	float a0, a1, a2;
	vec2 uv0 = hash_dir_uv(uv, v0, a0);
	vec2 uv1 = hash_dir_uv(uv, v1, a1);
	vec2 uv2 = hash_dir_uv(uv, v2, a2);
	vec2 ddx = dFdx(uv);
	vec2 ddy = dFdy(uv);

	out_alb = textureGrad(tex_a, uv0, ddx, ddy).rgb * w0
		+ textureGrad(tex_a, uv1, ddx, ddy).rgb * w1
		+ textureGrad(tex_a, uv2, ddx, ddy).rgb * w2;
	out_orm = textureGrad(tex_o, uv0, ddx, ddy).rgb * w0
		+ textureGrad(tex_o, uv1, ddx, ddy).rgb * w1
		+ textureGrad(tex_o, uv2, ddx, ddy).rgb * w2;
	out_nrm = textureGrad(tex_n, uv0, ddx, ddy).xyz * w0
		+ textureGrad(tex_n, uv1, ddx, ddy).xyz * w1
		+ textureGrad(tex_n, uv2, ddx, ddy).xyz * w2;
}

// Triplanar projection on steep cliff faces so granite/strata walls never smear vertically
void sample_triplanar_rock(
	sampler2D tex_a,
	sampler2D tex_o,
	sampler2D tex_n,
	vec3 world_pos,
	vec3 world_nrm,
	float scale,
	out vec3 out_alb,
	out vec3 out_orm,
	out vec3 out_nrm
) {
	vec3 bw = pow(abs(world_nrm), vec3(4.0));
	bw /= max(bw.x + bw.y + bw.z, 0.0001);

	vec2 uv_x = world_pos.zy * scale;
	vec2 uv_y = world_pos.xz * scale;
	vec2 uv_z = world_pos.xy * scale;

	out_alb = texture(tex_a, uv_x).rgb * bw.x + texture(tex_a, uv_y).rgb * bw.y + texture(tex_a, uv_z).rgb * bw.z;
	out_orm = texture(tex_o, uv_x).rgb * bw.x + texture(tex_o, uv_y).rgb * bw.y + texture(tex_o, uv_z).rgb * bw.z;
	out_nrm = texture(tex_n, uv_x).xyz * bw.x + texture(tex_n, uv_y).xyz * bw.y + texture(tex_n, uv_z).xyz * bw.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope_y = clamp(v_world_normal.y, 0.0, 1.0);
	// Multi-scale macro noise (60m & 160m wavelengths) breaking uniform hillside shading
	float macro_m = value_noise(v_world_pos.xz * 0.017 + vec2(3.1, 7.4));
	float macro_l = value_noise(v_world_pos.xz * 0.0063 + vec2(11.9, 2.3));
	float macro_combo = mix(macro_m, macro_l, 0.45);
	float micro_detail = value_noise(v_world_pos.xz * 0.65);

	float eff_peak_elev = mix(peak_elevation_m, peak_elevation_m - 6.5, clamp(snow_cover_01, 0.0, 1.0));
	float slope_thresh = cliff_slope_threshold + (macro_combo - 0.5) * 0.08;
	float rock_w = smoothstep(slope_thresh + 0.07, slope_thresh - 0.14, slope_y);
	float snow_noise_shift = (macro_combo - 0.5) * 2.4;
	float peak_w = smoothstep(eff_peak_elev - 1.6, eff_peak_elev + 3.4, v_world_pos.y + snow_noise_shift)
		* (1.0 - rock_w * 0.62)
		+ clamp(snow_cover_01 * 0.42 * smoothstep(0.62, 0.92, slope_y), 0.0, 0.55);
	peak_w = clamp(peak_w, 0.0, 1.0);
	float ground_w = max(1.0 - rock_w - peak_w, 0.0);
	float total_w = max(ground_w + rock_w + peak_w, 0.001);
	float gw = ground_w / total_w;
	float rw = rock_w / total_w;
	float pw = peak_w / total_w;

	// Macro tint variation across 50-180m expanses
	vec3 macro_tint = mix(vec3(0.86, 0.89, 0.85), vec3(1.14, 1.09, 1.02), macro_combo);
	vec3 proc_albedo = (color_ground.rgb * gw + color_rock.rgb * rw + color_peak.rgb * pw) * macro_tint
		+ vec3((micro_detail - 0.5) * 0.035);
	float proc_rough = clamp(mix(roughness_ground, roughness_rock, rw) + (macro_m - 0.5) * 0.10, 0.25, 0.98);

	vec2 tiled_uv = v_world_pos.xz * uv_world_scale;
	vec3 alb_g, orm_g, nrm_g;
	sample_stochastic_layer(tex_ground_albedo, tex_ground_orm, tex_ground_normal, tiled_uv, alb_g, orm_g, nrm_g);

	vec3 alb_r, orm_r, nrm_r;
	sample_triplanar_rock(tex_rock_albedo, tex_rock_orm, tex_rock_normal, v_world_pos, v_world_normal, uv_world_scale * 0.85, alb_r, orm_r, nrm_r);

	vec3 alb_p, orm_p, nrm_p;
	sample_stochastic_layer(tex_peak_albedo, tex_peak_orm, tex_peak_normal, tiled_uv * 0.82, alb_p, orm_p, nrm_p);

	// Close-range micro-detail relief (2.4x frequency) + height-biased splat weights
	vec3 micro_nrm = texture(tex_ground_normal, tiled_uv * 2.4).xyz;
	vec3 micro_rock_nrm = texture(tex_rock_normal, v_world_pos.xy * (uv_world_scale * 2.1)).xyz;
	float h_g = gw + orm_g.r * 0.24 * gw;
	float h_r = rw + orm_r.r * 0.28 * rw;
	float h_p = pw + orm_p.r * 0.20 * pw;
	float h_max = max(max(h_g, h_r), h_p) - 0.14;
	float bw_g = max(h_g - h_max, 0.0001);
	float bw_r = max(h_r - h_max, 0.0001);
	float bw_p = max(h_p - h_max, 0.0001);
	float bw_sum = bw_g + bw_r + bw_p;
	bw_g /= bw_sum; bw_r /= bw_sum; bw_p /= bw_sum;

	vec3 pbr_albedo = (alb_g * bw_g + alb_r * bw_r + alb_p * bw_p) * macro_tint;
	vec3 pbr_orm = orm_g * bw_g + orm_r * bw_r + orm_p * bw_p;
	vec3 base_nrm = normalize(nrm_g * bw_g + nrm_r * bw_r + nrm_p * bw_p);
	vec3 detail_nrm = mix(micro_nrm, micro_rock_nrm, bw_r);
	vec3 pbr_nrm = normalize(vec3(base_nrm.xy + (detail_nrm.xy - 0.5) * 0.42, base_nrm.z));

	vec3 final_albedo = mix(proc_albedo, pbr_albedo, use_pbr_textures);
	float final_rough = clamp(mix(proc_rough, pbr_orm.g, use_pbr_textures) + (macro_m - 0.5) * 0.08, 0.18, 0.98);

	// Wet shoreline darkening near water elevation + weather wetness darkening/specular gloss
	float bank_wet = smoothstep(water_level_y + 0.75, water_level_y - 0.18, v_world_pos.y);
	float surface_wet = clamp(max(bank_wet * 0.92, wetness_01 * (1.0 - bw_p * 0.7)), 0.0, 1.0);
	final_albedo *= mix(1.0, 0.56, surface_wet);
	final_rough = mix(final_rough, 0.26, surface_wet * 0.82);

	ALBEDO = clamp(final_albedo, vec3(0.02), vec3(0.88));
	AO = mix(1.0, pbr_orm.r, use_pbr_textures);
	ROUGHNESS = final_rough;
	METALLIC = mix(0.0, pbr_orm.b, use_pbr_textures);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), pbr_nrm, use_pbr_textures);
	NORMAL_MAP_DEPTH = use_pbr_textures * mix(1.02, 0.62, bw_p * 0.6);
}
