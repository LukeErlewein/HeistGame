shader_type spatial;
// The little city above the job table: edges glow, thin lines run up.
render_mode unshaded, blend_add, depth_draw_always, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.45, 1.0, 0.3);
uniform float strength = 0.55;

varying float high;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	float lines = 0.7 + 0.3 * step(0.5, fract(high * 90.0 - TIME * 0.35));
	float sweep = smoothstep(0.03, 0.0, abs(fract(high * 0.8 - TIME * 0.12) - 0.5));
	ALBEDO = tint * strength * (0.14 + edge * 1.1 + sweep * 0.5) * lines;
}
