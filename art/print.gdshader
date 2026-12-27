shader_type spatial;
// Turns the finished picture into a cheap colour print: eight flat inks,
// carved hatching for shade, wobbly outlines, and colour that sits a little
// off its lines. Goes on a 2 x 2 quad (see print.tscn).
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform vec3 inks[8] : source_color;
uniform vec3 black : source_color = vec3(0.08, 0.13, 0.12);
/** How far the colour is printed off its lines, in pixels at 720p. */
uniform float slip = 2.2;
uniform float line_width = 1.5;
uniform float wobble = 1.6;
/** Hatching lines per meter, for something one meter away. */
uniform float hatch_density = 60.0;
/** Light at which hatching stops, and at which it turns solid. */
uniform float lit = 0.3;
uniform float dark = 0.02;
/** How much of the ink the deepest shade covers. */
uniform float darkest = 0.72;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 view_at(vec2 uv, mat4 inv_projection) {
	vec4 v = inv_projection * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	return v.xyz / v.w;
}

vec3 normal_at(vec2 uv) {
	return normalize(texture(normals, uv).xyz * 2.0 - 1.0);
}

void fragment() {
	float scale = max(VIEWPORT_SIZE.y / 720.0, 0.5);
	vec2 pixel = scale / VIEWPORT_SIZE;
	vec2 grid = SCREEN_UV / pixel;
	vec2 shake = (vec2(noise(grid / 38.0), noise(grid / 38.0 + 71.0)) - 0.5) * 2.0 * wobble;
	vec2 uv = SCREEN_UV + shake * pixel;
	float raw_depth = texture(depths, uv).r;

	// The colour plate: the nearest of the eight inks, printed off its lines.
	vec3 color = textureLod(screen, uv + vec2(slip, slip * 0.7) * pixel, 0.0).rgb;
	float strength = max(max(color.r, color.g), color.b);
	vec3 pure = color / max(strength, 0.0001);
	vec3 ink = inks[0];
	float best = 100.0;
	for (int i = 0; i < 8; i++) {
		float top = max(max(inks[i].r, inks[i].g), inks[i].b);
		float miss = distance(sqrt(pure), sqrt(inks[i] / top));
		if (miss < best) {
			best = miss;
			ink = inks[i];
		}
	}
	float light = strength / max(max(max(ink.r, ink.g), ink.b), 0.001);

	if (raw_depth <= 0.0) {
		// The sky draws its own picture.
		ALBEDO = textureLod(screen, uv, 0.0).rgb;
	} else {
		vec3 view = view_at(uv, INV_PROJECTION_MATRIX);
		vec3 world = (INV_VIEW_MATRIX * vec4(view, 1.0)).xyz;
		vec3 normal = normal_at(uv);
		vec3 facing = abs(mat3(INV_VIEW_MATRIX) * normal);

		// Hatching sits on the world, so it doesn't swim when you look around.
		vec2 flat_spot = facing.y > 0.6 ? world.xz : (facing.x > facing.z ? world.zy : world.xy);
		float along = dot(flat_spot, vec2(0.8, 0.6));
		along += (noise(flat_spot * 2.0) - 0.5) * 0.08 + (noise(flat_spot * 0.5) - 0.5) * 0.35;
		// Far away, every other line fades out so they never get too fine.
		float far = log2(max(-view.z, 0.3));
		float thinning = fract(far);
		float density = hatch_density * 0.35 / exp2(floor(far));
		float at = along * density;
		float even = abs(at * 0.5 - round(at * 0.5)) * 4.0;
		float odd = abs(at * 0.5 + 0.5 - round(at * 0.5 + 0.5)) * 4.0;
		float shade = 1.0 - smoothstep(dark, lit, light);
		// Never quite solid, so you can always make out what is there.
		shade = min(shade * (0.86 + 0.28 * noise(flat_spot * density * 1.4)), darkest);
		float blur = density * -view.z * pixel.y * 2.0;
		float carved = smoothstep(even - blur, even + blur, shade * (1.0 + thinning) - 0.03);
		carved = max(carved, smoothstep(odd - blur, odd + blur, shade * (1.0 - thinning) - 0.03));

		// Outlines, where the surface turns or one thing is in front of another.
		float edge = 0.0;
		float reach = line_width * mix(0.7, 1.25, noise(grid / 23.0));
		vec2 ways[4] = { vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1) };
		float bump = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 near_uv = uv + ways[i] * pixel * reach;
			vec3 other = view_at(near_uv, INV_PROJECTION_MATRIX);
			bump += dot(other - view, normal);
			edge = max(edge, smoothstep(0.35, 0.6, 1.0 - dot(normal, normal_at(near_uv))));
		}
		edge = max(edge, smoothstep(0.02, 0.04, abs(bump) / -view.z));
		edge *= 1.0 - smoothstep(14.0, 45.0, -view.z) * 0.6;

		vec3 page = ink;
		// Very bright spots lose some ink.
		page = mix(page, vec3(0.78, 0.8, 0.62), 0.45 * smoothstep(1.3, 2.6, light));
		// Uneven ink, with specks that didn't take.
		page *= 0.94 + 0.1 * noise(grid / 2.2);
		// Anything painted black stays solid black.
		float inked = 1.0 - smoothstep(0.009, 0.012, strength);
		ALBEDO = mix(page, black, max(max(carved, edge), inked));
	}
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.62, 0.45), step(0.9965, hash(floor(grid / 1.6))) * 0.35);
}
