shader_type spatial;
// A far building: dark walls, rows of windows, some of them lit.

uniform float seed = 1.0;
uniform vec2 window = vec2(1.5, 2.4);
uniform float lit : hint_range(0.0, 1.0) = 0.25;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1)) + seed * 17.0) * 43758.5);
}

void fragment() {
	vec2 p = vec2(at.x + at.z, at.y) / window;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float pane = step(0.18, f.x) * step(f.x, 0.82) * step(0.2, f.y) * step(f.y, 0.8);
	float bars = step(0.03, abs(f.x - 0.5));
	float on = step(1.0 - lit, hash(cell)) * step(0.02, abs(sin(TIME * 0.05 + hash(cell + 3.0) * 60.0)));
	vec3 warm = mix(vec3(1.0, 0.55, 0.22), vec3(0.55, 0.9, 0.6), step(0.8, hash(cell + 7.0)));
	float blind = step(f.y, 0.25 + 0.6 * hash(cell + 11.0));
	ALBEDO = mix(vec3(0.028, 0.03, 0.034) * (0.7 + 0.6 * hash(floor(p * vec2(0.5, 1.0)) + 5.0)), vec3(0.008), pane);
	ROUGHNESS = mix(0.8, 0.08, pane);
	METALLIC = 0.1;
	EMISSION = warm * pane * bars * on * blind * (0.3 + 0.9 * hash(cell + 13.0));
}
