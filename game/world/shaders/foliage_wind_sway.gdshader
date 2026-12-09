shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.09, 0.16, 0.07, 1.0);
uniform vec4 tip_color : source_color = vec4(0.18, 0.27, 0.11, 1.0);
uniform vec4 backlight_color : source_color = vec4(0.24, 0.34, 0.14, 1.0);
uniform vec3 wind_velocity = vec3(3.2, 0.0, -1.1);
uniform vec3 trample_pos = vec3(9999.0, 0.0, 9999.0);
uniform float trample_radius = 1.45;
uniform vec3 u_actor_trample_pos = vec3(9999.0, 0.0, 9999.0);
uniform float u_actor_trample_radius = 1.55;
uniform vec3 u_secondary_trample_pos = vec3(9999.0, 0.0, 9999.0);
uniform vec3 u_trail_trample_pos = vec3(9999.0, 0.0, 9999.0);
uniform float sway_strength = 0.065;

uniform float is_tree_mode = 0.0;
uniform float height_scale_m = 0.62;
uniform float use_foliage_tex = 0.0;
uniform float use_foliage_normal = 0.0;
uniform float alpha_scissor_threshold = 0.38;
uniform sampler2D tex_foliage_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_foliage_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;

varying float v_height_t;
varying float v_flutter_t;
varying vec3 v_vert_ao;
varying vec3 v_inst_tint;

void vertex() {
	float h_norm = is_tree_mode > 0.5
		? clamp(max(VERTEX.y / max(height_scale_m, 1.0), COLOR.r), 0.0, 1.0)
		: clamp(VERTEX.y / max(height_scale_m, 0.25), 0.0, 1.0);
	float flutter_w = is_tree_mode > 0.5 ? COLOR.g : h_norm;
	v_height_t = h_norm;
	v_flutter_t = flutter_w;
	v_vert_ao = is_tree_mode > 0.5 ? vec3(1.0) : COLOR.rgb;
	v_inst_tint = dot(INSTANCE_CUSTOM.rgb, INSTANCE_CUSTOM.rgb) > 0.01 ? INSTANCE_CUSTOM.rgb : vec3(1.0);

	vec3 inst_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float wind_spd = length(wind_velocity.xz);
	vec2 wind_dir = wind_spd > 0.01 ? normalize(wind_velocity.xz) : vec2(1.0, 0.0);
	vec2 perp_dir = vec2(-wind_dir.y, wind_dir.x);

	float tree_phase_scale = is_tree_mode > 0.5 ? 0.55 : 1.0;
	float phase = TIME * (1.8 + wind_spd * 0.28) * tree_phase_scale + inst_origin.x * 0.45 + inst_origin.z * 0.37;
	float gust = 0.65 + 0.35 * sin(phase) + 0.18 * cos(phase * 2.1);

	float bend_amp = is_tree_mode > 0.5 ? (sway_strength * 0.45) : sway_strength;
	vec2 sway_xz = wind_dir * (wind_spd * bend_amp * gust * h_norm * h_norm);

	// Secondary branch gust oscillation + high-frequency leaf flutter
	float flutter = 0.0;
	if (is_tree_mode > 0.5 || use_foliage_tex > 0.5) {
		float leaf_phase = TIME * (5.2 + wind_spd * 0.65) + VERTEX.x * 2.7 + VERTEX.z * 2.3 + inst_origin.x * 0.8;
		flutter = sin(leaf_phase) * (0.022 + wind_spd * 0.007) * flutter_w;
	}

	// Multi-actor & lingering trail trample bend & flatten (grass & undergrowth mode)
	float crush = 0.0;
	vec2 push_xz = vec2(0.0);
	if (is_tree_mode < 0.5) {
		vec3 pts[4];
		pts[0] = u_actor_trample_pos;
		pts[1] = trample_pos;
		pts[2] = u_secondary_trample_pos;
		pts[3] = u_trail_trample_pos;
		float rads[4];
		rads[0] = u_actor_trample_radius;
		rads[1] = trample_radius;
		rads[2] = 1.35;
		rads[3] = u_actor_trample_radius * 0.85;
		float weights[4];
		weights[0] = 1.0;
		weights[1] = 1.0;
		weights[2] = 0.90;
		weights[3] = 0.62;

		for (int i = 0; i < 4; i++) {
			vec2 from_actor = inst_origin.xz - pts[i].xz;
			float actor_dist = length(from_actor);
			float y_dist = abs(inst_origin.y - pts[i].y);
			if (actor_dist < rads[i] && y_dist < 1.8) {
				float c_i = smoothstep(rads[i], 0.25, actor_dist) * weights[i];
				if (c_i > crush) {
					crush = c_i;
					vec2 push_dir = actor_dist > 0.02 ? normalize(from_actor) : wind_dir;
					push_xz = push_dir * (crush * 0.45 * h_norm);
				}
			}
		}
	}

	vec3 displaced_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	displaced_world.x += sway_xz.x + push_xz.x + perp_dir.x * flutter;
	displaced_world.z += sway_xz.y + push_xz.y + perp_dir.y * flutter;
	displaced_world.y += (flutter * 0.45) - (crush * 0.38 * h_norm);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(displaced_world, 1.0)).xyz;
}

void fragment() {
	vec3 ao_mul = mix(vec3(1.0), v_vert_ao, 0.68);
	if (use_foliage_tex > 0.5) {
		vec4 texel = texture(tex_foliage_albedo, UV);
		vec3 foliage_tint = mix(base_color.rgb, tip_color.rgb, v_height_t * 0.65);
		ALBEDO = clamp(texel.rgb * mix(vec3(1.0), foliage_tint * 1.45, 0.35) * v_inst_tint * ao_mul, vec3(0.02), vec3(0.86));
		ALPHA = texel.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
		ROUGHNESS = mix(0.74, 0.44, v_flutter_t);
		METALLIC = 0.0;
		if (use_foliage_normal > 0.5) {
			NORMAL_MAP = texture(tex_foliage_normal, UV).xyz;
			NORMAL_MAP_DEPTH = 0.85;
		}
		BACKLIGHT = backlight_color.rgb * clamp(0.35 + v_flutter_t * 0.65, 0.0, 1.0);
	} else {
		ALBEDO = clamp(mix(base_color.rgb, tip_color.rgb, v_height_t) * v_inst_tint * ao_mul, vec3(0.03), vec3(0.78));
		ROUGHNESS = mix(0.86, 0.72, v_height_t);
		METALLIC = 0.0;
		BACKLIGHT = backlight_color.rgb * clamp(0.24 + v_height_t * 0.56, 0.0, 0.85);
	}
}
