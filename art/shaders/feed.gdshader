shader_type canvas_item;
// The picture of a security camera: washed out, green, with scan lines.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform bool calm = false;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 middle = uv - 0.5;
	uv += middle * dot(middle, middle) * 0.06;
	float slip = calm ? 0.0 : step(0.997, fract(sin(floor(TIME * 7.0) * 91.7) * 437.5)) * 0.006;
	vec3 seen = vec3(texture(screen, uv + vec2(0.0012 + slip, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(0.0012 - slip, 0.0)).b);
	float light = dot(seen, vec3(0.35, 0.55, 0.2));
	light = pow(light, 0.72) * 1.15;
	vec3 color = mix(vec3(light) * vec3(0.72, 1.0, 0.62), seen * 1.3, 0.35);
	color *= 0.9 + 0.1 * sin(uv.y * 900.0);
	if (!calm) color += (fract(sin(dot(uv * 700.0 + TIME, vec2(12.9, 78.2))) * 43758.5) - 0.5) * 0.045;
	color *= 1.0 - dot(middle, middle) * 1.15;
	COLOR = vec4(color, 1.0);
}
