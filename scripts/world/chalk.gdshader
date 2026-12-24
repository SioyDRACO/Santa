shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// A hand-drawn ring on the floor. The outer line closes in on the inner one as something lands.
uniform float near = 0.0;
uniform vec4 colour : source_color = vec4(1.0, 0.86, 0.62, 1.0);

float line(float d, float r, float w) {
	return 1.0 - smoothstep(w * 0.6, w, abs(d - r));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float d = length(p) + 0.012 * sin(a * 7.0) + 0.008 * sin(a * 13.0 + 2.0);
	float grain = 0.72 + 0.28 * fract(sin(dot(floor(UV * 90.0), vec2(12.9898, 78.233))) * 43758.5453);
	float k = max(line(d, 0.34, 0.06), line(d, mix(0.93, 0.36, near), 0.05));
	k = max(k, (1.0 - smoothstep(0.0, 0.34, d)) * 0.5 * near);
	ALBEDO = mix(colour.rgb, vec3(1.0, 0.42, 0.24), near * 0.75);
	ALPHA = k * grain * 0.95;
}
