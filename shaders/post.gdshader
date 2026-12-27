shader_type canvas_item;
// Emissive bloom, volumetric light shafts and the colour grade.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float bloom = 0.4;
uniform float threshold = 0.62;
uniform float shafts = 0.06;
uniform vec3 shaft_color : source_color = vec3(1.0, 0.82, 0.55);
// Colour grade. split = 1 grades the left half (future) and right half (past) apart.
uniform float split = 0.0;
uniform vec3 left_tint : source_color = vec3(1.0);
uniform vec3 right_tint : source_color = vec3(1.0);
uniform float saturation = 1.06;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec3 base = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	vec3 glow = vec3(0.0);
	for (int level = 2; level <= 5; level++) {
		vec2 px = SCREEN_PIXEL_SIZE * pow(2.0, float(level));
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec3 s = textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px * 0.7, float(level)).rgb;
				glow += max(s - vec3(threshold), vec3(0.0));
			}
		}
	}
	glow /= 36.0;
	// Slanted shafts from the top left, broken up by drifting dusty air.
	float ray = SCREEN_UV.x * 1.6 - SCREEN_UV.y * 0.7;
	float beam = smoothstep(0.35, 1.0, sin(ray * 11.0 + TIME * 0.25) * 0.6 + sin(ray * 23.0 - TIME * 0.17) * 0.4);
	beam *= (1.0 - smoothstep(0.1, 0.95, SCREEN_UV.y)) * (0.4 + noise(SCREEN_UV * vec2(14.0, 9.0) + vec2(TIME * 0.2, -TIME * 0.12)));
	vec3 col = base + glow * bloom * 3.0 + shaft_color * beam * shafts;

	float side = step(0.5, SCREEN_UV.x);
	vec3 tint = mix(left_tint, mix(left_tint, right_tint, side), split);
	col *= tint;
	float grey = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(grey), col, saturation);
	col += vec3(0.008, 0.006, 0.024) * (1.0 - grey); // lifted, bluish shadows
	// A little more contrast and darker corners.
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.18);
	col *= 1.0 - smoothstep(0.45, 0.95, distance(SCREEN_UV, vec2(0.5))) * 0.45;
	COLOR = vec4(col, 1.0);
}
