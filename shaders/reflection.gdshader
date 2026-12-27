shader_type canvas_item;
// Planar reflection: mirrors the screen around the top edge of a floor.
// A procedural roughness map decides where it is polished and where it is matte.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float line_v = 0.8; // screen height of the floor, 0..1
uniform float strength = 0.4;
uniform float puddles = 0.0; // 1 = only in puddles (outdoors)
varying vec2 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float rough = noise(world / vec2(90.0, 14.0));
	float wave = sin(SCREEN_UV.y * 260.0 + TIME * 1.5) * 0.0015 * UV.y;
	vec2 mirrored = vec2(SCREEN_UV.x + wave, 2.0 * line_v - SCREEN_UV.y);
	float inside = step(0.0, mirrored.y) * step(mirrored.y, 1.0);
	// Rough stone blurs the picture.
	float spread = rough * 0.006 * (0.3 + UV.y);
	vec3 col = vec3(0.0);
	for (int i = -2; i <= 2; i++) {
		col += texture(screen_tex, mirrored + vec2(float(i) * spread * 0.5, 0.0)).rgb;
	}
	col /= 5.0;
	float shine = mix(1.0, 0.35, rough);
	float wet = smoothstep(0.55, 0.68, noise(world / vec2(120.0, 30.0) + 7.0));
	shine = mix(shine, wet * 1.4, puddles);
	COLOR = vec4(col, strength * shine * (1.0 - UV.y) * inside);
}
