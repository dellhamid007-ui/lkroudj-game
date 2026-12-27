shader_type canvas_item;
// Subsurface scattering for the characters: light wraps around the body and
// glows warm red through the thin edges of the pixel art.

uniform vec3 scatter_color : source_color = vec3(1.0, 0.38, 0.22);
uniform float wrap = 0.5;
uniform float scatter = 0.85;
varying float thin; // 1 on the outline of the body, worked out per pixel

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
	float around = texture(TEXTURE, UV + vec2(px.x, 0.0)).a * texture(TEXTURE, UV - vec2(px.x, 0.0)).a
			* texture(TEXTURE, UV + vec2(0.0, px.y)).a * texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	thin = 1.0 - step(0.5, around);
	COLOR.rgb += scatter_color * thin * 0.07;
}

void light() {
	float facing = dot(NORMAL, LIGHT_DIRECTION);
	float soft = clamp((facing + wrap) / (1.0 + wrap), 0.0, 1.0);
	float bleed = (soft - max(facing, 0.0)) + thin * scatter;
	vec3 lit = COLOR.rgb * soft + scatter_color * bleed * 0.45;
	LIGHT = vec4(lit * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
}
