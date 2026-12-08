shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.09, 0.16, 0.07, 1.0);
uniform vec4 tip_color : source_color = vec4(0.18, 0.27, 0.11, 1.0);
uniform vec3 wind_velocity = vec3(3.2, 0.0, -1.1);
uniform vec3 trample_pos = vec3(9999.0, 0.0, 9999.0);
uniform float trample_radius = 1.45;
uniform float sway_strength = 0.065;

varying float v_height_t;

void vertex() {
	float h_t = clamp(VERTEX.y / 0.62, 0.0, 1.0);
	v_height_t = h_t;

	vec3 inst_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float wind_spd = length(wind_velocity.xz);
	vec2 wind_dir = wind_spd > 0.01 ? normalize(wind_velocity.xz) : vec2(1.0, 0.0);

	float phase = TIME * (1.8 + wind_spd * 0.28) + inst_origin.x * 0.45 + inst_origin.z * 0.37;
	float gust = 0.65 + 0.35 * sin(phase) + 0.18 * cos(phase * 2.1);
	vec2 sway_xz = wind_dir * (wind_spd * sway_strength * gust * h_t * h_t);

	// Radial player/NPC trample bend & flatten
	vec2 from_actor = inst_origin.xz - trample_pos.xz;
	float actor_dist = length(from_actor);
	float y_dist = abs(inst_origin.y - trample_pos.y);
	float crush = 0.0;
	vec2 push_xz = vec2(0.0);
	if (actor_dist < trample_radius && y_dist < 1.8) {
		crush = smoothstep(trample_radius, 0.25, actor_dist);
		vec2 push_dir = actor_dist > 0.02 ? normalize(from_actor) : wind_dir;
		push_xz = push_dir * (crush * 0.42 * h_t);
	}

	vec3 displaced_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	displaced_world.x += sway_xz.x + push_xz.x;
	displaced_world.z += sway_xz.y + push_xz.y;
	displaced_world.y -= crush * 0.38 * h_t;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(displaced_world, 1.0)).xyz;
}

void fragment() {
	ALBEDO = clamp(mix(base_color.rgb, tip_color.rgb, v_height_t), vec3(0.03), vec3(0.75));
	ROUGHNESS = mix(0.86, 0.76, v_height_t);
	METALLIC = 0.0;
}
