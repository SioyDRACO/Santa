shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Painted wood, bare wood, cloth and brass. The model says how open each spot is (COLOR.r), how worn (g), and its own tone (b).

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 worn : source_color = vec3(0.88, 0.68, 0.44);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float repeats = 1.5;
uniform float streaks = 0.1;
uniform float bump = 0.3;
uniform float wear = 0.5;
uniform float rough = 0.42;
uniform float metal = 0.0;
uniform float fuzz = 0.0;
uniform float coat = 0.0;
uniform float glowing = 0.0;
uniform vec3 rise_tint : source_color = vec3(0.8, 0.08, 0.05);
uniform float rise = -1.0;  // how far up this part has gone red, in its own metres
varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	vec2 uv = UV * repeats;
	vec4 g = texture(grain, uv);
	float open = clamp(COLOR.r, 0.02, 1.0);  // the edges of thin triangles can run past the ends
	vec3 c = tint * (0.94 + 0.12 * COLOR.b);
	c *= mix(1.0, 0.66 + 0.5 * g.r, streaks);
	c *= 0.95 + 0.1 * g.b;
	float w = smoothstep(0.42, 0.86, COLOR.g + (g.g - 0.5) * 0.75) * wear;
	c = mix(c, worn * (0.8 + 0.3 * g.r), w);
	c = mix(c, rise_tint, smoothstep(0.03, -0.03, high - rise) * step(-0.99, rise));
	vec3 shade = pow(vec3(open), mix(vec3(1.25), vec3(0.6), clamp(c, vec3(0.0), vec3(1.0))));
	ALBEDO = c * shade;
	AO = open;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = fuzz > 0.0 ? 0.8 : clamp(rough + (g.g - 0.5) * 0.22 + w * 0.2, 0.05, 1.0);  // any rougher and the soft edge light covers all of it
	METALLIC = metal;
	SPECULAR = 0.5 * mix(0.35, 1.0, open);
	NORMAL_MAP = texture(grain_n, uv).rgb;
	NORMAL_MAP_DEPTH = bump;
	CLEARCOAT = coat * open;
	CLEARCOAT_ROUGHNESS = 0.22;
	RIM = fuzz;
	RIM_TINT = 0.6;
	EMISSION = c * glowing;
}
