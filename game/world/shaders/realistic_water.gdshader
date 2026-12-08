shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

// Physically Plausible River & Alpine Lake Water Shader (Stage 12.3)
// Features multi-wave analytical normals, Beer-Lambert depth absorption,
// Schlick Fresnel sky reflection, wind-scaled ripples, and shoreline foam.

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;

uniform vec4 shallow_color : source_color = vec4(0.06, 0.24, 0.27, 0.78);
uniform vec4 deep_color : source_color = vec4(0.015, 0.07, 0.10, 0.96);
uniform vec4 foam_color : source_color = vec4(0.86, 0.91, 0.94, 0.72);
uniform vec3 sky_reflect_color : source_color = vec3(0.42, 0.56, 0.72);

uniform vec2 flow_velocity = vec2(0.24, 0.10);
uniform float wind_strength : hint_range(0.0, 4.0) = 1.0;
uniform float wave_scale = 0.85;
uniform float wave_height = 0.035;
uniform float roughness_val : hint_range(0.02, 0.5) = 0.06;
uniform float foam_depth_m = 0.24;
uniform float use_depth_effects : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float wave_fbm(vec2 xz) {
	float t = TIME * (0.65 + wind_strength * 0.25);
	vec2 uv1 = xz * wave_scale + flow_velocity * t;
	vec2 uv2 = xz * (wave_scale * 2.1) - vec2(flow_velocity.y, -flow_velocity.x) * (t * 0.8);
	float h1 = vnoise(uv1);
	float h2 = vnoise(uv2);
	return (h1 * 0.62 + h2 * 0.38);
}

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = wave_fbm(v_world_pos.xz) - 0.5;
	VERTEX.y += h * wave_height * clamp(wind_strength, 0.35, 2.0);
}

void fragment() {
	vec2 xz = v_world_pos.xz;
	float eps = 0.14;
	float h_c = wave_fbm(xz);
	float h_x = wave_fbm(xz + vec2(eps, 0.0));
	float h_z = wave_fbm(xz + vec2(0.0, eps));
	float ripple_str = clamp(0.45 + wind_strength * 0.35, 0.25, 1.4);
	vec3 tangent_n = normalize(vec3((h_c - h_x) * ripple_str * 4.0, (h_c - h_z) * ripple_str * 4.0, 1.0));

	NORMAL_MAP = tangent_n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85;

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 4.2);

	float water_depth = 1.6;
	if (use_depth_effects > 0.5) {
		float raw_depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
		vec4 upos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
		vec3 pixel_view_pos = upos.xyz / max(upos.w, 0.0001);
		water_depth = max(VERTEX.z - pixel_view_pos.z, 0.0);
	}

	float absorb = 1.0 - exp(-water_depth * 1.35);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, clamp(absorb, 0.0, 1.0));
	water_col = mix(water_col, sky_reflect_color, clamp(fresnel * 0.52, 0.0, 0.64));

	float foam_noise = vnoise(xz * 3.8 + flow_velocity * TIME * 1.4);
	float shoreline_band = 1.0 - smoothstep(0.0, foam_depth_m, water_depth);
	float crest_foam = smoothstep(0.68, 0.86, h_c) * clamp((wind_strength - 0.8) * 0.35, 0.0, 0.45);
	float foam = clamp(shoreline_band * smoothstep(0.28, 0.65, foam_noise) + crest_foam, 0.0, 1.0);

	ALBEDO = mix(water_col, foam_color.rgb, foam * foam_color.a);
	ROUGHNESS = mix(roughness_val, 0.38, foam);
	SPECULAR = 0.72;
	METALLIC = 0.04;
	ALPHA = clamp(mix(shallow_color.a, deep_color.a, absorb) + fresnel * 0.22 + foam * 0.25, 0.45, 0.98);
}
