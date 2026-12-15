// Flashes the sprite with hit_color when it is hit.
shader_type canvas_item;

uniform vec4 hit_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float hit_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// COLOR already holds the texture, times the vertex color.
	COLOR.rgb = mix(COLOR.rgb, hit_color.rgb, hit_strength);
}
