shader_type spatial;
// A cheap monitor: lines of scrolling code, scan lines and a slow roll.

uniform vec3 color : source_color = vec3(0.45, 1.0, 0.12);
uniform float seed = 1.0;
uniform float power = 2.2;
uniform vec2 grid = vec2(34.0, 16.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.98, 78.23)) + seed * 3.7) * 43758.5);
}

void fragment() {
	vec2 uv = UV;
	float row_speed = floor(TIME * 3.0 + seed * 5.0);
	vec2 p = uv * grid;
	vec2 cell = floor(p) + vec2(0.0, row_speed);
	float width = hash(vec2(cell.y, 2.0));
	float mark = step(0.35, hash(cell)) * step(cell.x / grid.x, width) * step(0.25, fract(p.y)) * step(0.12, fract(p.x));
	float scan = 0.75 + 0.25 * sin(uv.y * 420.0);
	float roll = 1.0 + 0.5 * smoothstep(0.08, 0.0, abs(fract(uv.y - TIME * 0.17) - 0.5));
	float edge = smoothstep(0.0, 0.03, uv.x) * smoothstep(1.0, 0.97, uv.x) * smoothstep(0.0, 0.04, uv.y) * smoothstep(1.0, 0.96, uv.y);
	ALBEDO = vec3(0.01);
	ROUGHNESS = 0.12;
	EMISSION = color * (mark * 0.9 + 0.07) * scan * roll * edge * power;
}
