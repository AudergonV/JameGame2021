// Layer of the background: far layers fade into a colored mist, near ones are dark shapes.
shader_type canvas_item;

// Color of the mist at the top and at the bottom of the layer.
uniform vec3 mist_top : source_color = vec3(0.16, 0.12, 0.34);
uniform vec3 mist_bottom : source_color = vec3(0.10, 0.34, 0.42);
// Share of the mist in the color of the layer.
uniform float mist : hint_range(0.0, 1.0) = 0.5;
uniform float brightness : hint_range(0.0, 2.0) = 0.6;

void fragment() {
	vec3 mist_color = mix(mist_top, mist_bottom, smoothstep(0.2, 0.95, UV.y));
	COLOR.rgb = mix(COLOR.rgb * brightness, mist_color, mist);
}
