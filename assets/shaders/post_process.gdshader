// Last touch on the whole picture of the level, under the HUD: darker corners, a little more
// contrast, colder shadows and a slight split of the colors near the edges.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float vignette : hint_range(0.0, 1.0) = 0.45;
uniform float contrast : hint_range(0.5, 1.5) = 1.06;
uniform float saturation : hint_range(0.0, 2.0) = 1.12;
// Largest shift of the red and blue, in pixels of the screen.
uniform float color_split : hint_range(0.0, 8.0) = 1.5;
uniform vec3 shadow_tint : source_color = vec3(0.10, 0.06, 0.22);

void fragment() {
	vec2 from_center = SCREEN_UV - 0.5;
	float edge = dot(from_center, from_center) * 2.0;
	vec2 split = from_center * edge * color_split * 2.0 * SCREEN_PIXEL_SIZE;
	vec3 color;
	color.r = textureLod(screen, SCREEN_UV + split, 0.0).r;
	color.g = textureLod(screen, SCREEN_UV, 0.0).g;
	color.b = textureLod(screen, SCREEN_UV - split, 0.0).b;
	float light = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(light), color, saturation);
	color = max((color - 0.18) * contrast + 0.18, 0.0);
	color += shadow_tint * 0.35 * (1.0 - smoothstep(0.0, 0.25, light));
	color *= 1.0 - vignette * smoothstep(0.25, 1.0, edge);
	COLOR = vec4(color, 1.0);
}
