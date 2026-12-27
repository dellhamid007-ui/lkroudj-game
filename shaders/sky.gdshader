shader_type canvas_item;
render_mode unshaded;
// A night sky computed with high dynamic range values (the moon is far brighter
// than white), then tone mapped. Stands in for an HDRI panorama.

uniform vec2 moon = vec2(0.597, 0.536);
uniform float exposure = 0.9;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float sum = 0.0;
	float size = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += noise(p) * size;
		p *= 2.03;
		size *= 0.5;
	}
	return sum;
}

vec3 aces(vec3 x) {
	return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

void fragment() {
	vec3 sky = mix(vec3(0.004, 0.006, 0.022), vec3(0.055, 0.042, 0.19), smoothstep(0.15, 0.95, UV.y));
	sky += vec3(0.24, 0.10, 0.15) * pow(smoothstep(0.55, 1.0, UV.y), 3.0); // horizon
	float band = exp(-pow((UV.y - 0.25 - UV.x * 0.3) * 6.0, 2.0));
	float cloud = fbm(UV * vec2(9.0, 5.0) + vec2(TIME * 0.008, 0.0));
	sky += vec3(0.08, 0.09, 0.20) * band * smoothstep(0.35, 0.8, cloud);
	sky += vec3(0.05, 0.03, 0.09) * smoothstep(0.5, 0.85, fbm(UV * vec2(4.0, 3.0) - vec2(TIME * 0.005, 0.0)));
	float d = distance(UV * vec2(2.436, 1.0), moon * vec2(2.436, 1.0));
	sky += vec3(1.1, 1.3, 1.9) * exp(-d * 30.0) + vec3(0.06, 0.08, 0.15) * exp(-d * 4.0);
	COLOR = vec4(aces(sky * exposure), 1.0);
}
