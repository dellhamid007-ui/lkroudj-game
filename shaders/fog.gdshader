shader_type canvas_item;
// Volumetric ground mist made of drifting procedural noise.

uniform vec3 tint : source_color = vec3(0.6, 0.7, 1.0);
uniform float density = 0.2;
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
	float n = noise(world / vec2(110.0, 45.0) + vec2(TIME * 0.18, 0.0)) * 0.65
			+ noise(world / vec2(45.0, 22.0) - vec2(TIME * 0.3, TIME * 0.05)) * 0.35;
	float height = UV.y * UV.y; // thickest at the floor
	float sides = smoothstep(0.0, 0.03, UV.x) * smoothstep(0.0, 0.03, 1.0 - UV.x);
	COLOR = vec4(tint, density * height * sides * smoothstep(0.25, 0.85, n));
}
