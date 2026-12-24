shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// Fire on a flat card. lone makes a single candle flame; otherwise it is a row of tongues.
uniform float seed = 0.0;
uniform float tongues = 2.6;
uniform float speed = 1.0;
uniform float strength = 1.6;
uniform float lone = 0.0;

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
float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.03 + 11.3) * 0.28 + noise(p * 4.1 + 5.7) * 0.15 + 0.035;
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * speed;
	float f;
	if (lone > 0.5) {
		float lean = (noise(vec2(t * 1.6 + seed, seed * 3.0)) - 0.5) * 0.7 * y * y;
		float tall = 0.86 + 0.14 * noise(vec2(t * 3.1, seed + 9.0));
		float v = clamp(y / tall, 0.0, 1.0);
		float w = 0.52 * sqrt(v) * pow(1.0 - v, 0.72) * 1.9;
		f = smoothstep(1.0, 0.1, abs(x - lean) / max(0.001, w)) * step(y, tall);
		f *= mix(0.45, 1.0, smoothstep(0.0, 0.3, v));
	} else {
		vec2 p = vec2(UV.x * tongues + seed * 7.3, y * 1.5 - t * 1.3);
		float n = fbm(p + vec2(0.0, fbm(p * 1.4 + 4.7) * 0.8));
		float lift = 0.3 + 0.75 * noise(vec2(UV.x * tongues * 1.1 + seed * 3.1, t * 0.6));
		float h = lift * (1.0 - pow(abs(x), 3.0));
		f = clamp((h - y) * 1.55 + (n - 0.47) * 2.6 * smoothstep(0.0, 0.3, y), 0.0, 1.0);
		f *= smoothstep(1.0, 0.86, abs(x)) * smoothstep(1.0, 0.8, y);
	}
	vec3 c = mix(vec3(0.55, 0.035, 0.0), vec3(1.0, 0.20, 0.012), smoothstep(0.05, 0.4, f));
	c = mix(c, vec3(1.0, 0.47, 0.06), smoothstep(0.35, 0.75, f));
	c = mix(c, vec3(1.0, 0.80, 0.34), smoothstep(0.72, 1.0, f));
	ALBEDO = c * strength;
	ALPHA = smoothstep(0.02, 0.45, f) * mix(0.92, 1.0, lone);
}
