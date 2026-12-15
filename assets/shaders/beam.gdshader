// Laser beam: a white core with colored edges, and pulses of energy running along it. It is for
// a Line2D with a texture, which gives the UV across the beam.
shader_type canvas_item;
render_mode unshaded;

// Brightness of the edges and of the core. Above 1, they glow.
uniform float edge_glow : hint_range(0.0, 4.0) = 1.6;
uniform float core_glow : hint_range(0.0, 4.0) = 1.3;
// Share of the width taken by the core.
uniform float core_width : hint_range(0.0, 1.0) = 0.4;
// Pixels by second.
uniform float speed = 220.0;

varying vec2 along;

void vertex() {
	// The beam starts at the origin of the line.
	along = VERTEX;
}

void fragment() {
	float core = 1.0 - step(core_width, abs(UV.y - 0.5) * 2.0);
	float pulse = 0.85 + 0.3 * pow(sin((length(along) - TIME * speed) * 0.09) * 0.5 + 0.5, 2.0);
	// The color without its white part, for the edges.
	vec3 edge = COLOR.rgb - 0.75 * min(COLOR.r, min(COLOR.g, COLOR.b));
	COLOR.rgb = mix(edge * edge_glow, mix(vec3(1.0), COLOR.rgb, 0.3) * core_glow, core) * pulse;
}
