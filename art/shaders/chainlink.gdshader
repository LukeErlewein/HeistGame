shader_type spatial;
render_mode cull_disabled;
// Diamond wire mesh, drawn from the position so it fits a fence of any length.

varying vec2 spot;

void vertex() {
	spot = VERTEX.xy;
}

void fragment() {
	vec2 q = vec2(spot.x + spot.y, spot.x - spot.y) * 11.0;
	vec2 d = abs(fract(q) - 0.5);
	float wire = 0.5 - max(d.x, d.y);
	float blur = max(fwidth(q.x), 0.001);
	// Far away the wires get thinner than a pixel, so it turns into a dither.
	float solid = clamp((0.07 - wire) / blur + 0.5, 0.0, 1.0);
	solid = mix(solid, 0.26, smoothstep(0.3, 1.0, blur));
	ALBEDO = vec3(0.22, 0.24, 0.25);
	METALLIC = 0.8;
	ROUGHNESS = 0.45;
	ALPHA = solid;
	ALPHA_HASH_SCALE = 1.0;
}
