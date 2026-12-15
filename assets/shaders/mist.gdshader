// Mist drifting in front of the background. The noise repeats on the width of the layer.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D noise_texture : repeat_enable, filter_linear;
uniform vec3 mist_color : source_color = vec3(0.35, 0.5, 0.75);
uniform float opacity : hint_range(0.0, 1.0) = 0.25;
uniform float speed = 0.006;

void fragment() {
	vec2 uv = vec2(UV.x * 2.0, UV.y);
	float n = texture(noise_texture, uv + vec2(TIME * speed, 0.0)).r;
	n *= texture(noise_texture, uv * vec2(1.0, 1.7) + vec2(-TIME * speed * 1.6, 0.35)).r;
	// Thicker at the bottom of the cave, and no edge at the top.
	float fade = smoothstep(0.1, 0.8, UV.y);
	COLOR = vec4(mist_color, smoothstep(0.12, 0.5, n) * fade * opacity);
}
