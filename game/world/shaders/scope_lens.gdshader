shader_type canvas_item;

uniform vec2 aspect_scale = vec2(1.7777, 1.0);
uniform float lens_radius = 0.42;
uniform float eye_box_shadow : hint_range(0.0, 0.9) = 0.0;
uniform float vignette_softness = 0.035;
uniform int optic_mode = 0; // 0 = DAYLIGHT, 1 = NVG_GREEN, 2 = THERMAL_WH
uniform float enable_grain : hint_range(0.0, 1.0) = 1.0;
uniform float time_s = 0.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 surround_color : source_color = vec4(0.012, 0.015, 0.019, 0.97);
uniform vec4 glass_tint : source_color = vec4(0.015, 0.042, 0.035, 0.05);
uniform vec4 ar_coating_tint : source_color = vec4(0.05, 0.22, 0.17, 0.18);

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * aspect_scale;
	float dist = length(centered);
	float effective_r = max(lens_radius * (1.0 - eye_box_shadow * 0.48), 0.08);

	// Exterior scope tube shadow / eye-box relief
	float outer_mask = smoothstep(effective_r - vignette_softness, effective_r + 0.008, dist);
	// Realistic anti-reflective green/emerald peripheral lens coating + depth falloff
	float rim_factor = smoothstep(effective_r * 0.66, effective_r, dist);
	vec4 inner_col = mix(glass_tint, ar_coating_tint, rim_factor * 0.52);

	if (optic_mode == 1) {
		// AN/PVS-30 Gen-3 Phosphor Green Night Vision
		vec3 scene_rgb = texture(screen_tex, SCREEN_UV).rgb;
		float luma = dot(scene_rgb, vec3(0.299, 0.587, 0.114));
		float grain = (enable_grain > 0.5) ? (fract(sin(dot(UV * 190.0 + vec2(time_s * 7.3, -time_s * 5.1), vec2(12.9898, 78.233))) * 43758.5453) * 0.055) : 0.0;
		float gain = clamp(pow(clamp(luma * 1.75 + 0.04, 0.0, 1.0), 0.72) + grain, 0.0, 1.0);
		vec3 nvg_col = mix(vec3(0.02, 0.10, 0.04), vec3(0.48, 0.99, 0.52), gain);
		inner_col = vec4(nvg_col * mix(1.0, 0.72, rim_factor), 0.92);
	} else if (optic_mode == 2) {
		// UTC-xII FLIR White-Hot Thermal Clip-On
		vec3 scene_rgb = texture(screen_tex, SCREEN_UV).rgb;
		float luma = dot(scene_rgb, vec3(0.299, 0.587, 0.114));
		float scan = (enable_grain > 0.5) ? (0.96 + 0.04 * sin(SCREEN_UV.y * 420.0 + time_s * 6.0)) : 1.0;
		float heat = smoothstep(0.08, 0.88, luma) * scan;
		vec3 cold_bg = vec3(0.07, 0.10, 0.15);
		vec3 warm_mid = vec3(0.56, 0.63, 0.71);
		vec3 white_hot = vec3(0.98, 0.99, 1.0);
		vec3 flir = mix(cold_bg, warm_mid, clamp(heat * 1.35, 0.0, 1.0));
		flir = mix(flir, white_hot, smoothstep(0.62, 0.98, heat));
		inner_col = vec4(flir * mix(1.0, 0.80, rim_factor), 0.93);
	}

	float inner_rim_dark = smoothstep(effective_r * 0.78, effective_r, dist) * 0.58;
	vec4 col = mix(inner_col, surround_color, clamp(outer_mask + inner_rim_dark * (1.0 - outer_mask), 0.0, 1.0));
	COLOR = col;
}
