shader_type spatial;
// Fur, beards and fleece. The mesh is stacked in thin layers (Mats builds them) and every layer keeps only the
// strands that reach that high, so edges break up into real hairs.
render_mode cull_disabled, alpha_to_coverage, diffuse_burley;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 repeats = vec2(2.0);
uniform float len = 0.035;
uniform float droop = 0.3;
uniform float curl = 0.0;
uniform float shadow = 0.5;
uniform float sheen = 0.35;

varying vec3 rest;
varying vec3 weight;
varying float high;

void vertex() {
	high = COLOR.r;
	rest = UV2.y > 0.5 ? VERTEX : vec3(UV.x, -UV.y, UV2.x);
	weight = pow(abs(NORMAL), vec3(14.0));
	weight /= dot(weight, vec3(1.0));
	if (IN_SHADOW_PASS && high > 0.4) {
		VERTEX = vec3(0.0);
	} else {
		vec3 lean = normalize(NORMAL + vec3(0.0, -droop * high, 0.0));
		VERTEX += lean * len * high;
	}
}

void fragment() {
	vec2 bend = curl * high * vec2(sin(rest.y * 70.0 + rest.x * 40.0), cos(rest.x * 80.0 - rest.z * 50.0));
	vec3 p = rest * vec3(repeats.x, repeats.y, repeats.x) + vec3(bend.x, high * droop * 0.03 + bend.y, bend.x);
	vec3 f = texture(strands, p.xy).rgb * weight.z + texture(strands, p.xz).rgb * weight.y + texture(strands, p.zy).rgb * weight.x;
	float left = f.r * 1.15 - high;
	if (high > 0.01) {
		ALPHA = clamp(left / max(fwidth(left), 0.02) + 0.5, 0.0, 1.0);
		ALPHA_SCISSOR_THRESHOLD = 0.35;
		ALPHA_ANTIALIASING_EDGE = 0.3;
		ALPHA_TEXTURE_COORDINATE = p.xy * 512.0;
	} else {  // the skin under the fur is always solid
		ALPHA = 1.0;
		ALPHA_SCISSOR_THRESHOLD = 0.0;
		ALPHA_ANTIALIASING_EDGE = 0.0;
	}
	float deep = mix(shadow, 1.08, smoothstep(0.0, 0.85, high + f.r * 0.25));
	ALBEDO = tint.rgb * deep * mix(0.86, 1.08, f.g);
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	RIM = sheen * high;
	RIM_TINT = 0.6;
}
