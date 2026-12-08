shader_type spatial;
render_mode cull_disabled;

uniform vec3 wind_dir = vec3(1.0, 0.0, -0.25);
uniform float wind_strength = 4.5;
uniform vec4 base_color : source_color = vec4(0.18, 0.34, 0.16, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.85;

void vertex() {
	// Bend upper vertices according to wind vector and time-varying gust wave.
	float height_factor = clamp((VERTEX.y + 0.5), 0.0, 1.5);
	float phase = TIME * (1.8 + wind_strength * 0.25) + NODE_POSITION_WORLD.x * 0.35 + NODE_POSITION_WORLD.z * 0.2;
	float gust = sin(phase) * 0.65 + cos(phase * 2.1) * 0.35;
	vec3 sway = normalize(wind_dir + vec3(0.0001)) * (wind_strength * 0.045 * height_factor * height_factor * (0.6 + 0.4 * gust));
	VERTEX += sway;
}

void fragment() {
	ALBEDO = base_color.rgb;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
}
