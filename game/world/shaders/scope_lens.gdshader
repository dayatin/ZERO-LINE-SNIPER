shader_type canvas_item;

uniform vec2 aspect_scale = vec2(1.7777, 1.0);
uniform float lens_radius = 0.42;
uniform float eye_box_shadow : hint_range(0.0, 0.9) = 0.0;
uniform float vignette_softness = 0.035;
uniform vec4 surround_color : source_color = vec4(0.015, 0.018, 0.022, 0.96);
uniform vec4 glass_tint : source_color = vec4(0.02, 0.05, 0.04, 0.06);

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * aspect_scale;
	float dist = length(centered);
	float effective_r = max(lens_radius * (1.0 - eye_box_shadow * 0.48), 0.08);

	// Exterior scope bezel / peripheral darkening
	float outer_mask = smoothstep(effective_r - vignette_softness, effective_r + 0.008, dist);
	// Subtle inner optical ring shading near glass rim
	float inner_rim = smoothstep(effective_r * 0.72, effective_r, dist) * 0.45;

	vec4 col = mix(glass_tint, surround_color, clamp(outer_mask + inner_rim * (1.0 - outer_mask), 0.0, 1.0));
	COLOR = col;
}
