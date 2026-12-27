shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The display in your eye. Takes the flat picture of the panels and bends it
// round the view, with a little light around it. See ui/hud/lens.gd.

uniform vec2 sway = vec2(0.0);
uniform float bend = 1.0;
uniform float glitch = 0.0;
uniform float boot = 1.0;
uniform vec3 echo : source_color = vec3(1.0, 0.45, 0.18);

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	vec2 p = c;
	p.y *= 1.0 + 0.1 * bend * (1.0 - c.x * c.x);
	p.x *= 1.0 + 0.03 * bend * (1.0 - c.y * c.y);
	p += sway;
	float torn = hash(floor(UV.y * 46.0) + floor(TIME * 22.0) * 7.0);
	p.x += glitch * step(0.7, torn) * (torn - 0.85) * 0.4;
	vec2 at = p * 0.5 + 0.5;
	vec2 dot_size = TEXTURE_PIXEL_SIZE;
	vec4 sharp = texture(TEXTURE, at);
	vec3 light = texture(TEXTURE, at + dot_size * vec2(3.0, 1.0)).rgb + texture(TEXTURE, at + dot_size * vec2(-3.0, -1.0)).rgb
			+ texture(TEXTURE, at + dot_size * vec2(1.0, -3.0)).rgb + texture(TEXTURE, at + dot_size * vec2(-1.0, 3.0)).rgb;
	// A faint second picture, further off near the edge of the eye.
	vec3 ghost = texture(TEXTURE, at + c * (0.0016 + glitch * 0.012)).rgb;
	vec3 color = sharp.rgb + (light * 0.11 + dot(ghost, vec3(0.33)) * echo * 0.3) * bend * (1.0 - sharp.a * 0.7);
	float lines = 1.0 - 0.13 * bend * step(fract(FRAGCOORD.y / 3.0), 0.34);
	float inside = step(abs(p.x), 1.0) * step(abs(p.y), 1.0);
	// Switching on: opens from the middle line, patch by patch.
	float open = smoothstep(0.0, 0.25, boot * 1.5 - abs(c.y) - 0.25 * hash(floor(c.x * 14.0) + floor(c.y * 9.0) * 17.0));
	COLOR = vec4(color * lines, sharp.a) * inside * open;
}
