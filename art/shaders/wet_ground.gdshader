shader_type spatial;
// Wet road: asphalt with puddles that ripple in the rain and mirror the signs.

uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 0.35;
uniform float puddles : hint_range(0.0, 1.0) = 0.5;
uniform float rain : hint_range(0.0, 1.0) = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	// Whole numbers, so neighbouring squares always agree on their corners.
	uvec2 q = uvec2(ivec2(p) + 32768) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	uint m = (n ^ (n >> 15u)) * 2654435769u;
	return vec2(float(m >> 16u), float(m & 65535u)) / 65535.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x),
			mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

// Rings that spread from random drops.
vec2 ripples(vec2 p) {
	vec2 push = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (3.0 + float(layer) * 1.7) + float(layer) * 7.3;
		vec2 cell = floor(q);
		vec2 seed = hash2(cell);
		float age = fract(TIME * (0.8 + seed.y * 0.5) + seed.x);
		vec2 away = fract(q) - 0.5 - (hash2(cell + 4.0) - 0.5) * 0.4;
		float ring = length(away) - age * 0.45;
		push += normalize(away + 0.0001) * sin(ring * 60.0) * smoothstep(0.07, 0.0, abs(ring)) * (1.0 - age);
	}
	return push * rain;
}

void fragment() {
	vec2 uv = world.xz * tile;
	// Turned and bent, so the puddles do not show the square grid of the noise.
	vec2 spot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world.xz;
	spot += (vec2(noise(spot * 0.7 + 3.1), noise(spot * 0.7 + 17.7)) - 0.5) * 2.4;
	float dips = noise(spot * 0.45) * 0.55 + noise(mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6)) * spot * 1.1) * 0.29
			+ noise(world.xz * 3.3) * 0.16;
	float water = smoothstep(1.0 - puddles, 1.0 - puddles + 0.09, dips);
	ALBEDO = texture(color_map, uv).rgb * mix(0.75, 0.25, water);
	ROUGHNESS = mix(texture(rough_map, uv).r * 0.6 + 0.08, 0.02, water);
	SPECULAR = mix(0.5, 0.7, water);
	METALLIC = 0.0;
	NORMAL_MAP = mix(texture(normal_map, uv).rgb, vec3(0.5 + ripples(world.xz) * 0.12, 1.0), water);
	NORMAL_MAP_DEPTH = 0.9;
}
