// Shafts of light that fall through the cave, in front of the background. They repeat on the
// width of the layer.
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec3 light_color : source_color = vec3(0.45, 0.6, 0.95);
uniform float strength : hint_range(0.0, 1.0) = 0.12;
// How much the shafts lean, as a share of the width of the layer.
uniform float lean = 0.18;

// Light from 0 to 1, with a whole count of shafts on the width of the layer.
float shaft(float across, float count, float speed) {
	return sin((across * count + TIME * speed) * TAU) * 0.5 + 0.5;
}

void fragment() {
	float across = UV.x + UV.y * lean;
	float light = shaft(across, 5.0, 0.013) * shaft(across, 13.0, -0.021);
	light *= 0.6 + 0.4 * shaft(across, 31.0, 0.05);
	// They come from the top, and fade before the floor and at the top edge of the layer.
	light *= smoothstep(0.0, 0.2, UV.y) * (1.0 - smoothstep(0.25, 0.95, UV.y));
	COLOR = vec4(light_color * light * strength, 1.0);
}
