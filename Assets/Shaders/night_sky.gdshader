shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.004, 0.006, 0.014);
uniform vec3 horizon_color : source_color = vec3(0.018, 0.025, 0.042);
uniform vec3 ground_color : source_color = vec3(0.002, 0.003, 0.006);

uniform float star_scale = 150.0;
uniform float star_density = 0.958;
uniform float star_brightness = 3.2;
uniform float star_size = 0.16;

uniform float band_strength = 0.04;
uniform float horizon_glow = 0.06;

uniform vec3 moon_direction = vec3(-0.98769, 0.15643, -0.05174);
uniform vec3 moon_color : source_color = vec3(0.93, 0.95, 0.88);
uniform float moon_radius = 0.017;
uniform float moon_brightness = 4.5;
uniform sampler2D moon_texture : source_color, filter_linear, repeat_disable;
uniform float moon_texture_fill = 0.86;

uniform vec3 pole_axis = vec3(0.0, 0.745, -0.667);
uniform float sky_rotation = 0.0;

uniform vec3 dawn_color : source_color = vec3(0.12, 0.17, 0.3);
uniform float dawn_strength = 0.0;
uniform bool simple_sky = false;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

vec3 rotate_around_axis(vec3 v, vec3 axis, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return v * c + cross(axis, v) * s + axis * dot(axis, v) * (1.0 - c);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sky_dir = rotate_around_axis(dir, normalize(pole_axis), sky_rotation);
	float height = dir.y;

	vec3 col = mix(horizon_color, zenith_color, smoothstep(0.0, 0.6, height));
	col = mix(col, ground_color, smoothstep(0.0, -0.3, height));

	vec3 moon_dir = normalize(moon_direction);
	float moon_angle = acos(clamp(dot(dir, moon_dir), -1.0, 1.0));
	float disc_angle = moon_radius * moon_texture_fill;
	float moon_disc = 1.0 - smoothstep(disc_angle * 0.985, disc_angle, moon_angle);
	float moon_glow = exp(-moon_angle * 26.0) * 0.14 + exp(-moon_angle * 110.0) * 0.2;

	if (!simple_sky) {
		float band = clamp(1.0 - abs(dot(sky_dir, normalize(vec3(0.32, 0.58, -0.75)))), 0.0, 1.0);
		band = pow(band, 7.0);
		band *= 0.12 + 0.88 * noise3(sky_dir * 15.0) * (0.55 + 0.45 * noise3(sky_dir * 33.0));
		col += band * band_strength * vec3(0.55, 0.63, 0.88) * smoothstep(0.0, 0.25, height);
	}

	col += dawn_color * dawn_strength * exp(-abs(height) * 7.0);

	if (!simple_sky) {
		vec3 sample_point = sky_dir * star_scale;
		vec3 cell = floor(sample_point);
		vec3 local = fract(sample_point);
		vec3 rnd = hash33(cell);

		float dist = length(local - (vec3(0.3) + 0.4 * rnd));
		float core = smoothstep(star_size, 0.0, dist);
		float halo = smoothstep(star_size * 2.2, 0.0, dist);

		float present = step(star_density, hash13(cell + vec3(5.7, 1.3, 9.1)));
		float magnitude = 0.22 + 0.78 * pow(hash13(cell + vec3(19.1, 7.7, 3.3)), 3.0);
		float warmth = hash13(cell + vec3(31.7, 12.9, 2.1));
		vec3 tint = mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.88, 0.74), warmth);

		float above_horizon = smoothstep(-0.02, 0.10, height);
		col += (core + halo * 0.18) * present * magnitude * star_brightness * tint * above_horizon * (1.0 - moon_disc);
	}

	col += horizon_glow * exp(-abs(height) * 16.0) * vec3(0.06, 0.07, 0.11);

	if (moon_disc > 0.0) {
		vec3 moon_side = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir));
		vec3 moon_up = cross(moon_dir, moon_side);
		vec2 moon_uv = vec2(dot(dir, moon_side), dot(dir, moon_up)) / disc_angle * 0.5 + 0.5;
		vec3 surface = texture(moon_texture, moon_uv).rgb;
		float limb = 1.0 - 0.18 * smoothstep(disc_angle * 0.8, disc_angle, moon_angle);
		col += moon_color * moon_brightness * moon_disc * limb * surface;
	}
	col += moon_color * moon_brightness * moon_glow;

	COLOR = col;
}
