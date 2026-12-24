shader_type canvas_item;
// Softens and darkens the scene behind a menu, more on the side the words are on.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float k = 0.0;
uniform float reach = 0.62;

void fragment() {
	float lod = 3.4 * k;
	vec2 px = SCREEN_PIXEL_SIZE * exp2(lod) * 0.8;
	vec3 c = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			c += textureLod(screen, SCREEN_UV + vec2(float(i), float(j)) * px, lod).rgb * (i == 0 ? 2.0 : 1.0) * (j == 0 ? 2.0 : 1.0) / 16.0;
		}
	}
	float dark = mix(0.36, 0.84, smoothstep(reach, 0.0, UV.x)) * k;
	COLOR = vec4(mix(c, vec3(0.045, 0.028, 0.024), dark), 1.0);
}
