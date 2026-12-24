shader_type spatial;
// Fir boughs and petals: flat cards with see-through edges, lit softly from both sides.
render_mode cull_disabled, alpha_to_coverage, diffuse_burley;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind = 0.0;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xz += wind * (1.0 - UV.y) * vec2(sin(TIME * 1.3 + w.x * 1.7 + w.y), cos(TIME * 1.1 + w.z * 2.1 + w.y * 1.4)) * 0.03;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALBEDO = c.rgb * tint.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * 512.0;
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	BACKLIGHT = ALBEDO * 0.25;
}
