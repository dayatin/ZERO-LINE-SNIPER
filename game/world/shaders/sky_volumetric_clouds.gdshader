shader_type sky;

// Physical Rayleigh/Mie Atmospheric Sky + Dual-Layer Procedural Volumetric Clouds
// Stage 12.2: Designed for single-pass efficiency across Desktop Forward+ and Forward Mobile.

uniform vec3 sun_direction = vec3(0.45, 0.55, -0.70);
uniform vec3 sun_color : source_color = vec3(1.0, 0.94, 0.84);
uniform float sun_energy = 1.2;

uniform vec3 sky_top_color : source_color = vec3(0.11, 0.25, 0.50);
uniform vec3 sky_horizon_color : source_color = vec3(0.58, 0.68, 0.79);
uniform vec3 ground_color : source_color = vec3(0.09, 0.11, 0.10);

uniform vec3 cloud_lit_color : source_color = vec3(0.97, 0.96, 0.94);
uniform vec3 cloud_shadow_color : source_color = vec3(0.38, 0.45, 0.54);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.44;
uniform vec2 cloud_wind_offset = vec2(0.0, 0.0);
uniform float haze_strength : hint_range(0.0, 1.0) = 0.35;
uniform float moon_factor : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm4(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += amp * noise2(p);
		p = rot * p * 2.02;
		amp *= 0.5;
	}
	return v;
}

void sky() {
	vec3 rd = normalize(EYEDIR);
	vec3 sun_dir = normalize(sun_direction);
	float up = rd.y;

	// Upper sky dome: Rayleigh horizon-to-zenith gradient + horizon aerial haze
	float elev = clamp(up, 0.0, 1.0);
	float rayleigh_w = pow(1.0 - elev, 2.7);
	vec3 sky_col = mix(sky_top_color, sky_horizon_color, rayleigh_w);

	// Mie solar scattering & crisp solar disc
	float sun_dot = max(dot(rd, sun_dir), 0.0);
	float mie_halo = pow(sun_dot, 9.0) * 0.38 + pow(sun_dot, 64.0) * 0.55;
	float sun_disc = smoothstep(0.9991, 0.99985, sun_dot) * 4.5;
	sky_col += sun_color * (mie_halo + sun_disc) * clamp(sun_energy, 0.1, 2.0) * (1.0 - moon_factor * 0.75);

	// Dual-layer procedural clouds projected onto sky hemisphere above horizon
	if (up > 0.015) {
		vec2 plane_uv = rd.xz / (up + 0.16);
		float n_macro = fbm4(plane_uv * 0.55 + cloud_wind_offset);
		float n_detail = fbm4(plane_uv * 1.35 + cloud_wind_offset * 1.4 + vec2(4.2, -1.7));
		float raw_c = mix(n_macro, n_detail, 0.35);

		float thresh = mix(0.70, 0.25, cloud_coverage);
		float density = smoothstep(thresh, thresh + 0.16, raw_c);
		float horizon_fade = smoothstep(0.015, 0.14, up);
		density *= horizon_fade;

		// Directional self-shadow approximation along sun vector
		vec2 sun_step = sun_dir.xz * 0.09;
		float n_sun = fbm4((plane_uv + sun_step) * 0.55 + cloud_wind_offset);
		float self_lit = clamp(0.55 + (raw_c - n_sun) * 2.4 + pow(sun_dot, 6.0) * 0.35, 0.0, 1.0);
		vec3 c_col = mix(cloud_shadow_color, cloud_lit_color, self_lit);
		sky_col = mix(sky_col, c_col, clamp(density * 0.88, 0.0, 0.92));

		// Subtle high-altitude stars during night / clear sky
		if (moon_factor > 0.25 && up > 0.12) {
			float star_cell = hash21(floor(rd.xz / max(up, 0.2) * 140.0));
			float star = step(0.9965, star_cell) * moon_factor * (1.0 - density);
			sky_col += vec3(0.82, 0.88, 1.0) * star * 0.75;
		}
	}

	// Aerial perspective horizon mist band + ground hemisphere
	float horizon_mist = exp(-abs(up) * mix(16.0, 5.5, haze_strength)) * haze_strength;
	sky_col = mix(sky_col, sky_horizon_color, clamp(horizon_mist, 0.0, 0.85));

	if (up < 0.0) {
		float g_blend = smoothstep(0.0, -0.18, up);
		sky_col = mix(sky_horizon_color, ground_color, g_blend);
	}

	COLOR = sky_col;
}
