shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
// Where a trap hits: craft tape round the edge, and a fill that warms up just before it goes off.
uniform vec2 size = vec2(2.0, 1.4);
uniform float hot = 0.0;
uniform float gone = 0.0;
varying vec2 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	at = UV * size;
}

void fragment() {
	vec2 d = min(at, size - at);
	float edge = min(d.x, d.y);
	float torn = 0.006 * sin(at.x * 31.0) + 0.005 * sin(at.y * 43.0 + at.x * 17.0);
	float band = smoothstep(0.02, 0.028, edge + torn) * (1.0 - smoothstep(0.125, 0.133, edge + torn));
	float k = smoothstep(0.47, 0.5, abs(fract((at.x + at.y) * 1.9) - 0.5) * 2.0);
	vec3 tape = mix(vec3(0.93, 0.84, 0.66), vec3(0.80, 0.42, 0.06), k) * (0.93 + 0.07 * hash(floor(at * 70.0)));
	float beat = 0.5 + 0.5 * sin(TIME * mix(2.0, 24.0, hot));
	vec3 fill = mix(vec3(0.95, 0.55, 0.16), vec3(0.95, 0.12, 0.05), hot);
	float inside = step(0.13, edge);
	ALBEDO = mix(fill, tape, band);
	EMISSION = mix(fill * hot * 0.7 * beat, tape * 0.04, band);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	ALPHA = max(band * 0.96, inside * (0.05 + hot * 0.4 + 0.03 * beat)) * (1.0 - gone * 0.9);
}
