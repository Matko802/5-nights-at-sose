shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float contrast : hint_range(0.5, 3.0) = 1.8;
uniform float brightness : hint_range(-0.5, 0.5) = 0.03;
uniform float gain : hint_range(0.0, 3.0) = 1.35;
uniform float strength : hint_range(0.0, 1.0) = 0.9;
uniform vec3 tint : source_color = vec3(0.92, 0.025, 0.02);

void fragment() {
	vec3 source = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(source, vec3(0.299, 0.587, 0.114));
	float shaped = clamp((luma - 0.2) * contrast + 0.2 + brightness, 0.0, 1.0);
	vec3 red = tint * shaped * gain;
	COLOR = vec4(mix(source, red, strength), 1.0);
}
