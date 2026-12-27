shader_type spatial;
// Windows with fake rooms behind them. UV is meters along the wall and up.
// Every bay of 3 x 3 m is a room of its own: lit, dim or dark, some with
// curtains. The room is worked out from the view angle, so it has depth.

uniform float lit : hint_range(0.0, 1.0) = 0.45;
uniform float shop : hint_range(0.0, 1.0) = 0.0;
uniform float power = 1.0;
const float DEEP = 3.2;
const float SIZE = 3.0;
varying flat float home;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1)) + home * 17.31) * 43758.5);
}

void vertex() {
	// Two copies of a building should not have the same people at home.
	home = floor(dot(MODEL_MATRIX[3].xyz, vec3(1.0, 0.0, 1.7)));
}

void fragment() {
	vec2 cell = floor(UV / SIZE);
	vec2 at = fract(UV / SIZE) * SIZE;
	vec3 ray = vec3(-dot(VIEW, normalize(TANGENT)), -dot(VIEW, normalize(BINORMAL)), dot(VIEW, NORMAL));
	ray.z = max(ray.z, 0.05);
	// How far to the walls, the floor or ceiling, and the back.
	vec2 edge = mix(vec2(0.0), vec2(SIZE), step(0.0, ray.xy));
	vec2 far = (edge - at) / (ray.xy + vec2(0.0001) * sign(ray.xy + vec2(0.00001)));
	float back = DEEP / ray.z;
	float t = min(min(far.x, far.y), back);
	vec3 hit = vec3(at, 0.0) + ray * t;
	float r = hash(cell);
	float on = max(step(1.0 - lit, r), shop);
	vec3 lamp = mix(vec3(1.0, 0.62, 0.3), vec3(0.9, 0.85, 0.7), hash(cell + 3.0));
	lamp = mix(lamp, vec3(0.45, 0.85, 0.35), step(0.93, hash(cell + 5.0)));
	vec3 paint = mix(vec3(0.5, 0.42, 0.33), vec3(0.4, 0.44, 0.36), hash(cell + 9.0));
	vec3 color = paint;
	if (t == back) {
		// A shelf or a wardrobe, a picture, a door: dark shapes on the back wall.
		float w = 0.5 + hash(cell + 12.0);
		float x0 = hash(cell + 13.0) * 1.6;
		float inside = step(x0, hit.x) * step(hit.x, x0 + w) * step(hit.y, 1.2 + hash(cell + 14.0));
		float rows = step(0.12, fract(hit.y * 2.6)) * (0.5 + 0.5 * hash(floor(hit.xy * vec2(9.0, 2.6)) + cell));
		color = mix(color, vec3(0.16, 0.1, 0.06) + rows * vec3(0.18, 0.12, 0.07), inside);
		vec2 pic = abs(hit.xy - vec2(2.35, 1.75)) - vec2(0.28, 0.2);
		color = mix(color, vec3(0.1, 0.09, 0.07), step(max(pic.x, pic.y), 0.0) * (1.0 - inside));
	} else if (t == far.y) {
		color = ray.y > 0.0 ? vec3(0.6, 0.57, 0.5) : vec3(0.2, 0.13, 0.08);
	}
	// Light falls off from a lamp in the middle of the ceiling.
	float away = distance(hit, vec3(1.5, 2.6, 1.6));
	vec3 glow = color * lamp * 1.5 / (0.5 + away * away * 0.5);
	glow += lamp * 1.8 * smoothstep(0.22, 0.1, distance(hit.xz, vec2(1.5, 1.6))) * step(0.0, ray.y) * step(t, far.y);
	// Curtains hang on the glass itself. Some are shut.
	float shut = step(0.62, hash(cell + 21.0)) * (1.0 - shop);
	float open = 0.32 + 0.4 * hash(cell + 22.0);
	float cloth = max(shut, step(abs(at.x - 1.5) * -1.0, -1.05 + open * 0.5)) * (1.0 - shop);
	float folds = 0.72 + 0.28 * sin(at.x * 34.0 + sin(at.x * 7.0) * 2.0);
	vec3 fabric = mix(vec3(0.75, 0.5, 0.3), vec3(0.6, 0.6, 0.45), hash(cell + 23.0));
	glow = mix(glow, fabric * lamp * folds * 0.42 * smoothstep(3.4, 1.0, at.y), cloth);
	// A television in a dark room.
	float tv = step(0.86, hash(cell + 31.0)) * (1.0 - on);
	float flicker = 0.6 + 0.4 * sin(TIME * 7.0 + r * 40.0) * sin(TIME * 2.3 + r * 9.0);
	glow = glow * on * (0.5 + 0.7 * hash(cell + 33.0)) + color * vec3(0.5, 0.75, 0.6) * tv * flicker * 0.22;
	ALBEDO = vec3(0.012, 0.014, 0.016);
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ROUGHNESS = 0.06;
	EMISSION = glow * power;
}
