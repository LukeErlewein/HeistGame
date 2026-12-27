shader_type spatial;
render_mode unshaded;
// A giant LED screen on a building. `motif` picks what it shows:
// 0 an eye that looks around, 1 a steaming bowl, 2 a grabbing hand of bars,
// 3 a falling price chart, 4 a picture (assets/buildings/make_ads.gd). UV goes from 0 to 1.

uniform int motif = 0;
uniform vec3 color : source_color = vec3(0.45, 1.0, 0.12);
uniform vec3 second : source_color = vec3(1.0, 0.42, 0.1);
uniform vec2 dots = vec2(120.0, 160.0);
uniform float power = 2.2;
uniform sampler2D picture : source_color, hint_default_black, filter_linear_mipmap, repeat_disable;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float line(float d, float w) {
	return smoothstep(w, w * 0.4, abs(d));
}

void fragment() {
	vec2 cell = (floor(UV * dots) + 0.5) / dots;
	// Rows slip sideways now and then.
	float slip = step(0.985, hash(vec2(floor(cell.y * 14.0), floor(TIME * 6.0))));
	cell.x += slip * 0.12 * (hash(vec2(floor(TIME * 9.0), 2.0)) - 0.5);
	vec2 p = (cell - 0.5) * vec2(1.0, dots.y / dots.x) * 2.0;
	vec3 lit = vec3(0.0);
	if (motif == 0) {
		float beat = floor(TIME * 0.45);
		vec2 gaze = (vec2(hash(vec2(beat, 1.0)), hash(vec2(beat, 5.0))) - 0.5) * vec2(0.5, 0.2);
		gaze = mix((vec2(hash(vec2(beat - 1.0, 1.0)), hash(vec2(beat - 1.0, 5.0))) - 0.5) * vec2(0.5, 0.2), gaze, smoothstep(0.0, 0.12, fract(TIME * 0.45)));
		float blink = smoothstep(0.0, 0.05, abs(fract(TIME * 0.17) - 0.5));
		float lid = (0.52 - 0.6 * p.x * p.x) * blink;
		float inside = step(abs(p.y), lid);
		float iris = length(p - gaze);
		lit += color * line(abs(p.y) - lid, 0.04) * step(abs(p.x), 0.93);
		lit += color * inside * smoothstep(0.36, 0.34, iris) * (0.35 + 0.5 * step(0.5, fract(atan(p.y - gaze.y, p.x - gaze.x) * 6.0)));
		lit = mix(lit, second * 1.2, inside * smoothstep(0.15, 0.13, iris));
		lit += color * 0.1 * inside;
	} else if (motif == 1) {
		vec2 q = p + vec2(0.0, 0.0);
		float bowl = step(length(q - vec2(0.0, 0.05)), 0.62) * step(0.05, q.y);
		lit += second * bowl * (0.45 + 0.4 * step(0.5, fract(q.y * 7.0 + q.x * 0.6)));
		lit += color * line(q.y - 0.03, 0.05) * step(abs(q.x), 0.7);
		for (int i = 0; i < 4; i++) {
			float x = (float(i) - 1.5) * 0.28;
			float wave = sin(q.y * 7.0 + TIME * 2.0 + float(i) * 2.0) * 0.07;
			lit += vec3(1.0, 0.8, 0.6) * line(q.x - x - wave, 0.045) * step(q.y, -0.04) * smoothstep(-1.0, -0.2, q.y);
		}
		lit += color * line(q.x - q.y * 0.35 - 0.52, 0.03) * step(q.y, 0.1) * step(-0.9, q.y);
	} else if (motif == 2) {
		float n = floor((p.x + 1.0) * 6.0);
		float h = 0.2 + 0.75 * abs(sin(TIME * (0.6 + hash(vec2(n, 3.0))) + n * 1.7));
		float body = step(0.18, fract((p.x + 1.0) * 6.0)) * step(-h, p.y) * step(0.3, fract(p.y * 9.0));
		lit += mix(color, second, step(p.y, -0.45)) * body * 0.8 * step(p.y, 1.0);
	} else if (motif == 4) {
		lit = texture(picture, cell).rgb * 1.5;
	} else {
		float x = floor((p.x + 1.0) * 14.0) + floor(TIME * 3.0);
		float price = p.y + 0.35 - (p.x * 0.55) + (hash(vec2(x, 7.0)) - 0.5) * 0.35;
		lit += second * line(price, 0.05) + second * 0.13 * step(0.0, price);
		lit += color * 0.25 * step(0.94, fract(p.y * 3.0));
	}
	vec2 led = fract(UV * dots) - 0.5;
	float bulb = smoothstep(0.55, 0.2, length(led));
	// From far away the bulbs blur together.
	float far = smoothstep(0.25, 0.8, fwidth(UV.x * dots.x));
	float scan = 0.82 + 0.18 * sin(UV.y * 30.0 - TIME * 5.0);
	ALBEDO = (lit * mix(bulb, 0.55, far) * scan + color * 0.012) * power;
}
