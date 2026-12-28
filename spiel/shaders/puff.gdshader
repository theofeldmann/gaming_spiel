shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
// Weicher Rauch: Fläche, die immer zur Kamera schaut
uniform sampler2D t_wear : repeat_enable;
varying vec4 v_c;
varying float v_r;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	v_r = fract(MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].y);
	v_c = INSTANCE_CUSTOM;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(t_wear, UV * 0.4 + v_r).a;
	float a = smoothstep(1.0, 0.1, length(p) + (n - 0.5) * 0.9);
	ALBEDO = v_c.rgb;
	ALPHA = a * v_c.a;
	NORMAL = normalize(vec3(p.x, -p.y, 0.9));
}
