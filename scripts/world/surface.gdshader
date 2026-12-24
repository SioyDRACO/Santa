shader_type spatial;
// Every textured thing in the game. Colour, bumps and shine each come from their own picture, so wool, wood and tin
// catch the light differently. Moulded shapes are wrapped by where each point sits at rest (kept in the UV sets),
// flat-sided ones use their own UVs, so grain runs along the plank.
render_mode diffuse_burley;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fold_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float repeats = 2.0;
uniform float bumps = 1.0;
uniform float folds = 0.0;
uniform float roughness = 0.9;
uniform float metallic = 0.0;
uniform float sheen = 0.3;
uniform float warm = 0.0;
uniform float satin = 0.0;
uniform vec3 stain : source_color = vec3(0.45, 0.4, 0.42);
uniform float sparkle = 0.0;
uniform bool world = false;

varying vec3 rest;
varying vec3 weight;
varying flat float own;
varying float shade;

void vertex() {
	own = !world && UV2.y > 0.5 ? 1.0 : 0.0;
	rest = world ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * vec3(1.0, -1.0, 1.0) * -1.0 : vec3(UV.x, UV.y, UV2.x);
	shade = own > 0.5 ? max(UV2.x, 0.05) : clamp(world ? 0.0 : UV2.y / 0.45, 0.0, 1.0);
	weight = pow(abs(world ? normalize(MODEL_NORMAL_MATRIX * NORMAL) : NORMAL), vec3(6.0));
	weight /= dot(weight, vec3(1.0));
	if (own < 0.5) {
		TANGENT = normalize(vec3(0.0, 0.0, -1.0) * abs(NORMAL.x) + vec3(1.0, 0.0, 0.0) * (abs(NORMAL.y) + abs(NORMAL.z)));
		BINORMAL = normalize(vec3(0.0, 1.0, 0.0) * (abs(NORMAL.x) + abs(NORMAL.z)) + vec3(0.0, 0.0, -1.0) * abs(NORMAL.y));
	}
}

vec4 around(sampler2D tex, vec3 w, vec3 p) {
	if (own > 0.5) {
		return texture(tex, p.xy);
	}
	p *= vec3(1.0, -1.0, 1.0);
	return texture(tex, p.xy) * w.z + texture(tex, p.xz) * w.y + texture(tex, p.zy * vec2(-1.0, 1.0)) * w.x;
}

void fragment() {
	vec3 p = rest * repeats;
	ALBEDO = around(albedo_tex, weight, p).rgb * tint.rgb * (own > 0.5 ? vec3(shade) : mix(vec3(1.0), stain, shade));
	vec3 n = around(normal_tex, weight, p).rgb;
	if (folds > 0.0) {
		vec3 f = around(fold_tex, weight, rest * 1.3).rgb;
		n.xy = (n.xy - 0.5) * bumps + (f.xy - 0.5) * folds + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	} else {
		NORMAL_MAP_DEPTH = bumps;
	}
	NORMAL_MAP = n;
	ROUGHNESS = clamp(roughness * around(rough_tex, weight, p).r * 1.3, 0.05, 1.0);
	METALLIC = metallic;
	SPECULAR = 0.4;
	RIM = sheen;
	RIM_TINT = 0.75;
	EMISSION = ALBEDO * warm;
	ANISOTROPY = satin;
	if (sparkle > 0.0) {
		vec3 c = floor(rest * 150.0);
		vec3 h = fract(sin(vec3(dot(c, vec3(12.98, 78.23, 37.72)), dot(c, vec3(39.35, 11.14, 83.16)), dot(c, vec3(73.16, 52.24, 9.15)))) * 43758.55);
		EMISSION += sparkle * pow(max(dot(normalize(h - 0.5), normalize(VIEW + vec3(0.2, 0.4, 0.0))), 0.0), 60.0) * smoothstep(0.02, 0.0, fwidth(rest.x)) * vec3(0.9, 0.95, 1.0);
	}
}
