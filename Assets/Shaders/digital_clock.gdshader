shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float time_minutes = 0.0;
uniform vec3 screen_color : source_color = vec3(0.004, 0.018, 0.01);
uniform vec3 digit_color : source_color = vec3(0.28, 1.0, 0.52);
uniform float digit_brightness = 1.8;
uniform float glow_strength = 0.55;

float rect(vec2 p, vec2 center, vec2 half_size, float softness) {
	vec2 d = abs(p - center) - half_size;
	return 1.0 - smoothstep(-softness, softness, max(d.x, d.y));
}

float segment(vec2 p, int i, float softness) {
	if (i == 0) {
		return rect(p, vec2(0.5, 0.055), vec2(0.38, 0.045), softness);
	}
	if (i == 1) {
		return rect(p, vec2(0.945, 0.28), vec2(0.045, 0.19), softness);
	}
	if (i == 2) {
		return rect(p, vec2(0.945, 0.72), vec2(0.045, 0.19), softness);
	}
	if (i == 3) {
		return rect(p, vec2(0.5, 0.945), vec2(0.38, 0.045), softness);
	}
	if (i == 4) {
		return rect(p, vec2(0.055, 0.72), vec2(0.045, 0.19), softness);
	}
	if (i == 5) {
		return rect(p, vec2(0.055, 0.28), vec2(0.045, 0.19), softness);
	}
	return rect(p, vec2(0.5, 0.5), vec2(0.38, 0.045), softness);
}

float digit_mask(int d) {
	if (d == 0) {
		return 63.0;
	}
	if (d == 1) {
		return 6.0;
	}
	if (d == 2) {
		return 91.0;
	}
	if (d == 3) {
		return 79.0;
	}
	if (d == 4) {
		return 102.0;
	}
	if (d == 5) {
		return 109.0;
	}
	if (d == 6) {
		return 125.0;
	}
	if (d == 7) {
		return 7.0;
	}
	if (d == 8) {
		return 127.0;
	}
	return 111.0;
}

float digit(vec2 p, int d, float softness) {
	float mask = digit_mask(d);
	float on = 0.0;
	for (int i = 0; i < 7; i++) {
		float bit = mod(floor(mask / pow(2.0, float(i))), 2.0);
		if (bit > 0.5) {
			on = max(on, segment(p, i, softness));
		}
	}
	return on;
}

float cell(vec2 uv, float x0, float width, int d, float y0, float height, float softness) {
	vec2 p = vec2((uv.x - x0) / width, (uv.y - y0) / height);
	if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
		return 0.0;
	}
	return digit(p, d, softness);
}

void fragment() {
	vec2 uv = UV;
	float hour_value = floor(time_minutes / 60.0);
	float minute_value = mod(floor(time_minutes), 60.0);
	int hour_digit = int(clamp(hour_value, 0.0, 6.0));
	int minute_tens = int(floor(minute_value / 10.0));
	int minute_ones = int(mod(minute_value, 10.0));

	float softness = max(fwidth(uv.x), fwidth(uv.y)) * 1.5;
	float on = 0.0;
	on = max(on, cell(uv, 0.13, 0.19, hour_digit, 0.22, 0.56, softness));
	on = max(on, cell(uv, 0.46, 0.19, minute_tens, 0.22, 0.56, softness));
	on = max(on, cell(uv, 0.68, 0.19, minute_ones, 0.22, 0.56, softness));
	float blink = step(0.5, fract(time_minutes * 2.0));
	on = max(on, rect(uv, vec2(0.39, 0.38), vec2(0.022, 0.022), softness) * blink);
	on = max(on, rect(uv, vec2(0.39, 0.62), vec2(0.022, 0.022), softness) * blink);

	float vignette = smoothstep(0.95, 0.25, length((uv - 0.5) * vec2(1.15, 1.7)));
	vec3 background = screen_color * (0.55 + 0.45 * vignette);
	background *= 0.92 + 0.08 * sin(uv.y * 240.0);

	vec3 col = background + digit_color * on * digit_brightness;
	col += digit_color * on * glow_strength * 0.35;
	ALBEDO = col;
}
