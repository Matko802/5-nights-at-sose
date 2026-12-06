shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float radius : hint_range(0.05, 1.0) = 0.3;
uniform float softness : hint_range(0.01, 1.0) = 0.45;
uniform vec3 tint : source_color = vec3(0.0, 0.0, 0.0);

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.0, 0.9);
	float dist = length(centered);
	float vignette = smoothstep(radius, radius + softness, dist);
	COLOR = vec4(tint, vignette * strength);
}
