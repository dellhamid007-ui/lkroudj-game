shader_type canvas_item;
// Procedural noise: stains and uneven stone, fixed in the world so it never swims.

uniform float amount = 0.34;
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
	vec2 p = floor(world / 4.0) * 4.0; // keep the pixel-art grid
	float stains = noise(p / 130.0) * 0.6 + noise(p / 47.0) * 0.3 + noise(p / 13.0) * 0.1;
	COLOR.rgb *= 1.0 + (stains - 0.5) * amount * 2.0;
}
