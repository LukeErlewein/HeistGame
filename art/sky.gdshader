shader_type sky;
// A flat printed night: big cut-paper stars and one huge ringed planet.

uniform vec3 night : source_color = vec3(0.16, 0.09, 0.17);
uniform vec3 low : source_color = vec3(0.42, 0.23, 0.35);
uniform vec3 star : source_color = vec3(0.91, 0.85, 0.36);
uniform vec3 planet : source_color = vec3(0.94, 0.54, 0.47);
uniform vec3 stripe : source_color = vec3(0.82, 0.54, 0.11);
uniform vec3 ring : source_color = vec3(0.87, 0.9, 0.82);
uniform vec3 black : source_color = vec3(0.08, 0.13, 0.12);
uniform vec3 planet_way = vec3(-0.45, 0.42, 1.0);
uniform float planet_size = 0.42;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = EYEDIR;
	float bands = dir.y * 9.0 + sin(atan(dir.x, dir.z) * 5.0) * 0.18;
	vec3 color = bands < 1.6 ? low : night;
	// Torn stripes of haze above the horizon.
	if (bands < 3.4 && fract(bands * 2.2) < 0.55 - bands * 0.13) {
		color = low;
	}
	// Four-pointed stars.
	vec2 map = vec2(atan(dir.x, dir.z) * 7.0, dir.y * 9.0);
	vec2 cell = floor(map);
	vec2 at = fract(map) - 0.5 - (vec2(hash(cell), hash(cell + 9.0)) - 0.5) * 0.6;
	float size = 0.05 + 0.13 * hash(cell + 3.0);
	if (hash(cell + 5.0) > 0.45 && dir.y > 0.12 && sqrt(abs(at.x)) + sqrt(abs(at.y)) < sqrt(size)) {
		color = star;
	}
	// The planet.
	vec3 way = normalize(planet_way);
	vec3 side = normalize(cross(way, vec3(0, 1, 0)));
	vec3 up = cross(side, way);
	vec2 p = vec2(dot(dir, side), dot(dir, up)) / planet_size;
	if (dot(dir, way) > 0.0) {
		float turn = 0.35;
		p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
		float r = length(p);
		float hoop = length(p * vec2(1.0, 4.6));
		bool on_ring = hoop > 1.3 && hoop < 1.85 && !(hoop > 1.5 && hoop < 1.56);
		if (r < 0.92) {
			color = fract(p.y * 2.6 + sin(p.x * 3.0) * 0.12) < 0.42 ? stripe : planet;
			float shade = clamp((p.x * 0.8 - p.y * 0.4 + 0.35) * 0.9, 0.0, 1.0);
			if (abs(fract((p.x + p.y * 0.8) * 13.0) - 0.5) * 2.0 < shade) {
				color = black;
			}
		}
		if (r < 0.95 && r > 0.915) {
			color = black;
		}
		if (on_ring && (r > 0.95 || p.y < 0.0)) {
			color = ring;
		}
		if ((abs(hoop - 1.3) < 0.03 || abs(hoop - 1.85) < 0.03) && (r > 0.95 || p.y < 0.0)) {
			color = black;
		}
	}
	COLOR = color;
}
