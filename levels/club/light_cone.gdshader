shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The part of a moving light you can see in the fog. Set per lamp by party.gd.

uniform vec3 color : source_color = vec3(1.0, 0.5, 0.2);
uniform float power = 0.3;

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = color * power * pow(1.0 - UV.y * 2.0 < 0.0 ? 0.0 : 1.0 - UV.y * 2.0, 1.4) * facing * facing;
}
