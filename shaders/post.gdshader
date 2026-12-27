shader_type canvas_item;
// Emissive bloom (bright pixels bleed light) and volumetric light shafts.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float bloom = 0.4;
uniform float threshold = 0.62;
uniform float shafts = 0.03;
uniform vec3 shaft_color : source_color = vec3(1.0, 0.82, 0.55);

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
	// Slanted shafts falling from the top left, slowly drifting.
	float ray = SCREEN_UV.x * 1.6 - SCREEN_UV.y * 0.7;
	float beam = smoothstep(0.45, 1.0, sin(ray * 11.0 + TIME * 0.25) * 0.6 + sin(ray * 23.0 - TIME * 0.17) * 0.4);
	beam *= 1.0 - smoothstep(0.1, 0.95, SCREEN_UV.y);
	vec3 col = base + glow * bloom * 3.0 + shaft_color * beam * shafts;
	// Darker corners and a little more contrast.
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.18);
	col *= 1.0 - smoothstep(0.45, 0.95, distance(SCREEN_UV, vec2(0.5))) * 0.45;
	COLOR = vec4(col, 1.0);
}
