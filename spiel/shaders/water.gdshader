shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
#include "grid.gdshaderinc"
uniform sampler2D t_wave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color = vec3(0.015, 0.09, 0.22);
uniform vec3 shallow : source_color = vec3(0.05, 0.42, 0.50);
varying vec3 v_pos;
void vertex() { v_pos = VERTEX; }
vec3 waves(vec2 p) {
	vec2 a = texture(t_wave, p + TIME * vec2(0.012, 0.007)).rg + texture(t_wave, p * 1.9 - TIME * vec2(0.009, 0.014)).rg - 1.0;
	return vec3(a, 0.0);
}
void fragment() {
	vec3 u = normalize(v_pos);
	vec3 w = pow(abs(u), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 a = waves(v_pos.zy * 0.11), b = waves(v_pos.xz * 0.11), c = waves(v_pos.xy * 0.11);
	vec3 n = normalize(u + (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z) * 0.7);
	vec3 g = to_grid(u);
	float bed = field(int(g.z), g.xy).y + 0.42;      // Tiefe unter dem Wasser
	if (bed > 0.06) { discard; }                      // an Land gibt es kein Wasser, auch nicht in Gruben
	float depth = clamp(-bed / 1.1, 0.0, 1.0);
	float foam = smoothstep(0.20, 0.0, abs(-bed - 0.10 - 0.07 * sin(TIME * 0.8 + v_pos.x * 1.3 + v_pos.y)) - 0.02 + (a.x + b.y + c.x) * 0.25);
	ALBEDO = mix(mix(shallow, deep, depth), vec3(0.75, 0.86, 0.95), foam * 0.8);
	ALPHA = clamp(mix(0.55, 0.96, depth) + foam * 0.3, 0.0, 1.0);
	ROUGHNESS = mix(0.07, 0.7, foam);
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
