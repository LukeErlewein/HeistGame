shader_type spatial;
render_mode cull_back;
// Glass tiles with lamps under them. Every beat other tiles light up.

uniform vec2 tiles = vec2(7.0, 6.0);
uniform vec3 one : source_color = vec3(0.45, 1.0, 0.12);
uniform vec3 two : source_color = vec3(1.0, 0.42, 0.1);
uniform vec3 three : source_color = vec3(1.0, 0.12, 0.05);
/// Counts up with the music, set by party.gd.
uniform float beat = 0.0;
uniform float power = 1.0;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * tiles;
	vec2 cell = floor(at);
	vec2 inside = fract(at);
	float now = floor(beat);
	float pick = hash(vec3(cell, now));
	float before = hash(vec3(cell, now - 1.0));
	float fade = exp(-3.0 * fract(beat));
	vec3 color = pick < 0.34 ? one : pick < 0.72 ? two : three;
	float lit = step(0.55, hash(vec3(cell.yx, now + 7.0))) * (0.35 + 0.65 * fade);
	lit += step(0.55, hash(vec3(cell.yx, now + 6.0))) * step(before, 0.6) * 0.12 * fade;
	vec2 rim = smoothstep(vec2(0.0), vec2(0.05), inside) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - inside);
	float tile = rim.x * rim.y;
	// Lamps are brightest in the middle of their tile.
	float lamp = 1.0 - 0.55 * length(inside - 0.5) * 1.4;
	ALBEDO = mix(vec3(0.02), vec3(0.055), tile);
	METALLIC = mix(0.9, 0.1, tile);
	ROUGHNESS = mix(0.4, 0.12, tile);
	EMISSION = color * (lit * 1.7 + 0.05) * tile * lamp * power;
}
