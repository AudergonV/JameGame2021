// Tiles of the cave: gives the rock some relief under the lights, and makes the paint, the
// crystals and the mushrooms shine by themselves.
shader_type canvas_item;

const float TILE = 16.0;
// Columns of a block of paint tiles in the atlas, see PaintTiles.
const float PAINT_COLUMNS = 3.0;
const float PAINT_COLORS = 5.0;
const float PAINT_ROWS = 2.0;

// Makes up for the ambient light, in linear color. LevelLighting sets it.
uniform vec3 exposure = vec3(1.0);
// How much the relief bends the light.
uniform float relief : hint_range(0.0, 8.0) = 3.0;
// Brightness of the bright colors of the decor, and of the paint.
uniform float decor_glow : hint_range(0.0, 4.0) = 0.9;
uniform float paint_glow : hint_range(0.0, 4.0) = 1.25;
// Light waves running along the paint.
uniform float wave_strength : hint_range(0.0, 2.0) = 0.7;

varying vec2 world;
// Color of the pixel under the lights: the pixels that shine take less of them.
varying vec3 lit_color;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Height of the relief: the lighter, the higher.
float height(vec4 pixel) {
	return dot(pixel.rgb, vec3(0.3, 0.6, 0.1)) * pixel.a;
}

void fragment() {
	vec2 tile = floor(UV / TEXTURE_PIXEL_SIZE / TILE);
	// Stay inside the tile: its neighbors in the atlas are not its neighbors in the level.
	vec2 low = (tile * TILE + 0.5) * TEXTURE_PIXEL_SIZE;
	vec2 high = ((tile + 1.0) * TILE - 0.5) * TEXTURE_PIXEL_SIZE;
	vec2 px = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	vec2 py = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	float right = height(textureLod(TEXTURE, clamp(UV + px, low, high), 0.0));
	float left = height(textureLod(TEXTURE, clamp(UV - px, low, high), 0.0));
	float bottom = height(textureLod(TEXTURE, clamp(UV + py, low, high), 0.0));
	float top = height(textureLod(TEXTURE, clamp(UV - py, low, high), 0.0));
	NORMAL = normalize(vec3(vec2(left - right, top - bottom) * relief, 1.0));

	// Bright and saturated pixels shine: the rock is neither.
	float brightest = max(COLOR.r, max(COLOR.g, COLOR.b));
	float darkest = min(COLOR.r, min(COLOR.g, COLOR.b));
	float saturation = (brightest - darkest) / max(brightest, 0.001);
	float shine = smoothstep(0.35, 0.6, saturation) * smoothstep(0.12, 0.3, brightest);
	float color_index = floor(tile.x / PAINT_COLUMNS);
	bool is_paint = tile.y < PAINT_ROWS && color_index >= 1.0 && color_index < PAINT_COLORS;
	float glow = is_paint ? paint_glow : decor_glow;
	if (is_paint) {
		// Waves along the paint, on the pixel grid.
		vec2 pixel = floor(world);
		float wave = sin(pixel.x * 0.11 - TIME * 2.2) * 0.5 + 0.5;
		wave *= sin(pixel.x * 0.037 + TIME * 0.9) * 0.5 + 0.5;
		glow += wave_strength * pow(wave, 3.0);
	}
	lit_color = COLOR.rgb * (1.0 - 0.8 * shine);
	COLOR.rgb *= mix(vec3(1.0), exposure * glow, shine);
}

void light() {
	// Flat rock takes the light as it is. The slopes take more on the side of the light, and
	// less on the other side.
	float slope = 1.0 + dot(NORMAL.xy, LIGHT_DIRECTION.xy) * 1.5;
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * lit_color * max(slope, 0.0), LIGHT_COLOR.a);
}
