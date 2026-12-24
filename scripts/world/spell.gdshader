shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
// The sleeping spell: a soft ring of glitter rolling outwards from Santa.
uniform float grow = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, 1.0);
	float d = length(p);
	float r = grow;
	float ring = exp(-pow((d - r) * 9.0, 2.0));
	float wash = smoothstep(r, r * 0.2, d) * 0.22;
	vec2 g = p * 46.0;
	vec2 id = floor(g);
	float s = hash(id);
	float star = step(0.8, s) * smoothstep(0.34, 0.0, length(fract(g) - 0.5)) * max(0.0, 0.4 + 0.6 * sin(TIME * (4.0 + s * 9.0) + s * 40.0));
	vec3 c = mix(vec3(0.42, 0.55, 1.0), vec3(1.0, 0.86, 0.55), smoothstep(-0.1, 0.12, d - r));
	ALBEDO = c * (ring * 0.5 + wash) + vec3(1.0, 0.93, 0.75) * star * (ring + wash) * 2.2;
	ALPHA = (1.0 - smoothstep(0.72, 1.0, grow)) * smoothstep(1.0, 0.9, d);
}
