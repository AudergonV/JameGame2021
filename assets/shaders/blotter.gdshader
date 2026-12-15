// The Blotter: its paper, the only light gray of its images, takes the color of the paint it
// drank, from the bottom up. It flashes like the other sprites, see flash.gdshader.
shader_type canvas_item;

// Rows of paper of its tallest image.
const float PAPER_ROWS = 9.0;

uniform vec4 paint : source_color = vec4(1.0);
// Share of the paper that is wet.
uniform float fill : hint_range(0.0, 1.0) = 0.0;
// Brightness of the wet paper: the paint shines in the dark.
uniform float shine : hint_range(0.0, 4.0) = 1.0;
uniform vec4 hit_color : source_color = vec4(1.0);
uniform float hit_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float brightest = max(COLOR.r, max(COLOR.g, COLOR.b));
	float darkest = min(COLOR.r, min(COLOR.g, COLOR.b));
	bool is_paper = brightest > 0.3 && darkest > 0.5 * brightest;
	// Whole rows of pixels, counted from the bottom of the image.
	float row = floor((1.0 - UV.y) / TEXTURE_PIXEL_SIZE.y);
	if (is_paper && row < round(fill * PAPER_ROWS)) {
		COLOR.rgb = paint.rgb * brightest * shine;
	}
	COLOR.rgb = mix(COLOR.rgb, hit_color.rgb, hit_strength);
}
