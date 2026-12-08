shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 color_ground : source_color = vec4(0.16, 0.21, 0.14, 1.0);
uniform vec4 color_rock : source_color = vec4(0.24, 0.25, 0.26, 1.0);
uniform vec4 color_peak : source_color = vec4(0.68, 0.72, 0.76, 1.0);
uniform float cliff_slope_threshold = 0.72;
uniform float peak_elevation_m = 12.5;
uniform float roughness_ground = 0.90;
uniform float roughness_rock = 0.84;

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
	float n_detail = (hash21(floor(v_world_pos.xz * 2.5)) - 0.5) * 0.045;
	float slope_y = clamp(v_world_normal.y, 0.0, 1.0);
	float rock_w = smoothstep(cliff_slope_threshold + 0.08, cliff_slope_threshold - 0.16, slope_y);
	float peak_w = smoothstep(peak_elevation_m - 1.5, peak_elevation_m + 3.5, v_world_pos.y) * (1.0 - rock_w * 0.55);
	float ground_w = max(1.0 - rock_w - peak_w, 0.0);
	float total_w = max(ground_w + rock_w + peak_w, 0.001);

	vec3 albedo_blend = (
		color_ground.rgb * ground_w +
		color_rock.rgb * rock_w +
		color_peak.rgb * peak_w
	) / total_w + vec3(n_detail);

	ALBEDO = clamp(albedo_blend, vec3(0.03), vec3(0.88));
	ROUGHNESS = mix(roughness_ground, roughness_rock, rock_w);
	METALLIC = 0.0;
}
