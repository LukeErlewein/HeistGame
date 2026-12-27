shader_type spatial;
// Little mirrors. Each one faces its own way, so they catch the lamps in turn.

uniform float power = 1.0;


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 grid = UV * vec2(36.0, 18.0);
	vec2 cell = floor(grid);
	vec2 inside = fract(grid);
	float tile = step(0.07, inside.x) * step(0.07, inside.y) * step(inside.x, 0.93) * step(inside.y, 0.93);
	float turn = hash(cell);
	float flash = pow(0.5 + 0.5 * sin(turn * 60.0 + TIME * (0.6 + turn) + VIEW.x * 40.0), 14.0);
	vec3 color = turn < 0.4 ? vec3(1.0, 0.7, 0.4) : turn < 0.7 ? vec3(0.6, 1.0, 0.4) : vec3(1.0, 0.95, 0.85);
	ALBEDO = mix(vec3(0.02), vec3(0.6), tile);
	METALLIC = tile;
	ROUGHNESS = 0.2;
	EMISSION = color * tile * (0.12 + 2.4 * flash) * power;
}
