shader_type canvas_item;
// Planar reflection: mirrors the screen around the top edge of a floor.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float line_v = 0.8; // screen height of the floor, 0..1
uniform float strength = 0.35;

void fragment() {
	float wave = sin(SCREEN_UV.y * 260.0 + TIME * 1.5) * 0.0015 * UV.y;
	vec2 mirrored = vec2(SCREEN_UV.x + wave, 2.0 * line_v - SCREEN_UV.y);
	float inside = step(0.0, mirrored.y) * step(mirrored.y, 1.0);
	COLOR = vec4(texture(screen_tex, mirrored).rgb, strength * (1.0 - UV.y) * inside);
}
