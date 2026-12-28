shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color = vec3(0.45, 0.6, 1.0);
uniform float strength = 0.5;
void fragment() {
	float d = clamp(abs(dot(NORMAL, VIEW)) / 0.45, 0.0, 1.0);
	ALBEDO = color;
	ALPHA = pow(d, 2.0) * strength;
}
