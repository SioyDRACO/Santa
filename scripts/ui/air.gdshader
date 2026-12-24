shader_type canvas_item;
// Soft dark corners, and a steamy smudge where Santa hit the glass.
uniform float indoor = 0.0;
uniform float smudge = 0.0;
uniform float aspect = 1.78;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float dark = smoothstep(0.38, 1.05, length(p * vec2(0.74, 1.0))) * mix(0.55, 0.62, indoor);
	vec3 c = mix(vec3(0.012, 0.018, 0.06), vec3(0.055, 0.022, 0.014), indoor);
	// A face, two hands and a belly, in steam.
	vec2 q = p - vec2(0.02, 0.02);
	float s = smoothstep(0.24, 0.12, length(q * vec2(1.0, 0.85)));
	s = max(s, smoothstep(0.1, 0.05, length(q - vec2(-0.42, -0.04))));
	s = max(s, smoothstep(0.1, 0.05, length(q - vec2(0.42, -0.04))));
	s *= smudge * (0.35 + 0.4 * noise(p * 9.0) + 0.2 * noise(p * 23.0));
	COLOR = vec4(mix(c, vec3(0.93, 0.95, 0.97), clamp(s * 1.6, 0.0, 1.0)), max(dark, s * 0.55));
}
