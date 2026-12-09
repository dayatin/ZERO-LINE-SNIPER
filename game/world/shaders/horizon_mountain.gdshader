shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Photorealistic Layered Alpine Mountain & Canyon Horizon Shader (Subphase 22.1)
// Blends forest-skirt foothills, striated granite/sandstone crag rock, slope-gated alpine
// snowcaps, sun-directional rim light, and exponential aerial perspective fog.

uniform vec4 col_forest : source_color = vec4(0.11, 0.16, 0.11, 1.0);
uniform vec4 col_granite : source_color = vec4(0.23, 0.25, 0.27, 1.0);
uniform vec4 col_granite_dark : source_color = vec4(0.13, 0.14, 0.16, 1.0);
uniform vec4 col_snow : source_color = vec4(0.84, 0.88, 0.92, 1.0);
uniform vec4 col_haze : source_color = vec4(0.58, 0.67, 0.77, 1.0);

uniform vec3 sun_direction = vec3(0.42, 0.52, -0.74);
uniform float forest_line_y = 95.0;
uniform float snowline_y = 215.0;
uniform float haze_strength : hint_range(0.0, 1.0) = 0.45;
uniform float haze_start_m = 520.0;
uniform float haze_end_m = 3300.0;
uniform float is_arid : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm4(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 r = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = r * p * 2.05;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_w = normalize(v_world_normal);
	float slope_up = clamp(n_w.y, 0.0, 1.0);
	float h_y = v_world_pos.y;

	// Multi-scale rock strata and ridge detail in world meters
	float crag_macro = fbm4(v_world_pos.xz * 0.0045);
	float crag_fine = fbm4(v_world_pos.xz * 0.019 + vec2(h_y * 0.012, -h_y * 0.009));
	float strata = sin(h_y * 0.085 + crag_macro * 4.5) * 0.5 + 0.5;

	// Base rock color blends stratified dark crevices & sunlit crag ridges
	vec3 rock_col = mix(col_granite_dark.rgb, col_granite.rgb, clamp(crag_fine * 0.72 + strata * 0.32, 0.0, 1.0));
	// Sun-facing rock highlights
	vec3 s_dir = normalize(sun_direction);
	float ndl = clamp(dot(n_w, s_dir), 0.0, 1.0);
	rock_col *= mix(0.82, 1.14, ndl);

	// Forested lower alpine skirt (only on gentler foothills below forest_line_y)
	float alt_forest = 1.0 - smoothstep(forest_line_y - 38.0, forest_line_y + 28.0, h_y + (crag_macro - 0.5) * 35.0);
	float slope_forest = smoothstep(0.62, 0.86, slope_up);
	float w_forest = clamp(alt_forest * slope_forest * (1.0 - is_arid * 0.75), 0.0, 1.0);
	vec3 skirt_col = mix(col_forest.rgb * 0.82, col_forest.rgb * 1.18, crag_fine);

	// Slope-gated snowline above snowline_y (sheer cliffs shed snow to reveal dark granite ridges)
	float snow_alt = smoothstep(snowline_y - 22.0, snowline_y + 68.0, h_y + (crag_macro - 0.5) * 44.0);
	float snow_slope = smoothstep(0.46, 0.78, slope_up);
	float w_snow = clamp(snow_alt * snow_slope * (1.0 - is_arid), 0.0, 1.0);

	vec3 surf = mix(rock_col, skirt_col, w_forest);
	surf = mix(surf, col_snow.rgb, w_snow);

	// Subtle relief normal perturbation for crisp mountain crags under directional light
	float eps_h = crag_fine - 0.5;
	vec3 micro_n = normalize(n_w + vec3(dFdx(eps_h) * 2.4, 0.0, dFdy(eps_h) * 2.4));
	NORMAL = (VIEW_MATRIX * vec4(micro_n, 0.0)).xyz;

	// Aerial perspective atmospheric depth haze
	float dist_m = length(v_world_pos);
	float dist_t = smoothstep(haze_start_m + 220.0, haze_end_m, dist_m);
	float haze_amt = clamp(dist_t * mix(0.22, 0.84, haze_strength), 0.0, 0.86);
	float low_valley_mist = (1.0 - smoothstep(-10.0, 85.0, h_y)) * 0.26 * dist_t;
	float total_haze = clamp(haze_amt + low_valley_mist, 0.0, 0.86);

	ALBEDO = mix(surf, col_haze.rgb, total_haze);
	ROUGHNESS = mix(mix(0.92, 0.96, w_forest), 0.76, w_snow);
	SPECULAR = mix(0.18, 0.38, w_snow);
}
