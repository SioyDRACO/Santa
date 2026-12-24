shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Where a present goes: a circle stitched into the floor in warm thread, brighter when he is holding something for it.
uniform float lit = 0.4;
uniform vec4 thread : source_color = vec4(1.0, 0.83, 0.52, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + TIME * 0.02;
	float dash = smoothstep(0.30, 0.36, abs(fract(a * 22.0) - 0.5) * -1.0 + 0.66);
	float line = (1.0 - smoothstep(0.018, 0.03, abs(d - 0.86))) * dash;
	float glow = pow(max(0.0, 1.0 - d), 1.6) * 0.5 + exp(-pow((d - 0.86) * 9.0, 2.0)) * 0.22;
	float beat = 0.88 + 0.12 * sin(TIME * 2.6);
	ALBEDO = thread.rgb * (1.0 + 0.6 * lit);
	ALPHA = clamp(line * (0.35 + 0.65 * lit) + glow * lit * beat, 0.0, 1.0);
}
