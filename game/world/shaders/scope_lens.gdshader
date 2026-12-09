shader_type canvas_item;

uniform vec2 aspect_scale = vec2(1.7777, 1.0);
uniform float lens_radius = 0.42;
uniform float eye_box_shadow : hint_range(0.0, 0.9) = 0.0;
uniform float vignette_softness = 0.035;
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
	float inner_rim_dark = smoothstep(effective_r * 0.78, effective_r, dist) * 0.58;

	vec4 col = mix(inner_col, surround_color, clamp(outer_mask + inner_rim_dark * (1.0 - outer_mask), 0.0, 1.0));
	COLOR = col;
}
