shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "grid.gdshaderinc"
uniform sampler2D t_soil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_clay : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_stone : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_ground : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 aim_pos = vec3(0.0);
uniform float aim_on = 0.0;
uniform float aim_size = 0.62;
uniform float build_on = 0.0;
uniform vec3 violet : source_color = vec3(0.75, 0.48, 1.0);
uniform vec3 grass_a : source_color = vec3(0.10, 0.25, 0.10);
uniform vec3 grass_b : source_color = vec3(0.25, 0.42, 0.14);
uniform vec3 sand : source_color = vec3(0.78, 0.68, 0.48);
uniform vec3 soil : source_color = vec3(0.40, 0.275, 0.19);
uniform vec3 clay : source_color = vec3(0.70, 0.41, 0.25);
uniform vec3 stone : source_color = vec3(0.47, 0.49, 0.58);
instance uniform vec3 chunk = vec3(0.0);   // Seite, x, y
varying vec2 v_field;
varying vec3 v_pos;
varying vec3 v_n;
varying vec2 v_g;

vec3 at(int f, vec2 g) {
	vec2 s = field(f, g);
	return dir_of(f, g) * (radius + s.y - s.x);
}

void vertex() {
	int f = int(chunk.x + 0.5);
	vec2 g = chunk.yz + UV * 10.0;
	v_field = field(f, g);
	vec3 p = dir_of(f, g) * (radius + v_field.y - v_field.x);
	vec3 a = at(f, g + vec2(0.12, 0.0)) - at(f, g - vec2(0.12, 0.0));
	vec3 b = at(f, g + vec2(0.0, 0.12)) - at(f, g - vec2(0.0, 0.12));
	VERTEX = p;
	NORMAL = normalize(cross(a, b));
	v_n = NORMAL;
	v_pos = p;
	v_g = g;
}

// Textur von drei Seiten auflegen; gibt Höhe und Farbschwankung, n = gebogene Richtung
vec2 cover(sampler2D t, vec3 p, vec3 w, inout vec3 n, float bend) {
	vec4 x = texture(t, p.zy);
	vec4 y = texture(t, p.xz);
	vec4 z = texture(t, p.xy);
	vec3 d = vec3(0.0, x.g - 0.5, x.r - 0.5) * w.x + vec3(y.r - 0.5, 0.0, y.g - 0.5) * w.y + vec3(z.r - 0.5, z.g - 0.5, 0.0) * w.z;
	n = normalize(n + d * bend);
	return x.ba * w.x + y.ba * w.y + z.ba * w.z;
}

void fragment() {
	vec3 n = normalize(v_n);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 up = normalize(v_pos);
	float far = smoothstep(60.0, 200.0, length(VERTEX));
	float bend = mix(1.7, 0.4, far);
	vec3 n_s = n, n_c = n, n_t = n, n_g = n, n_big = n;
	vec2 g = cover(t_ground, v_pos * 0.55, w, n_g, bend * 0.8);
	vec2 big = cover(t_ground, v_pos * 0.07, w, n_big, 0.0);
	vec2 s = cover(t_soil, v_pos * 0.42, w, n_s, bend);
	vec2 c = cover(t_clay, v_pos * 0.30, w, n_c, bend);
	vec2 t = cover(t_stone, v_pos * 0.26, w, n_t, bend * 1.1);
	float d = v_field.x;
	float e = v_field.y;
	// ausgefranste Ränder zwischen den Schichten
	float k_soil = smoothstep(-0.004, 0.012, d - 0.012 - (g.x - 0.5) * 0.03);
	float k_clay = smoothstep(-0.05, 0.05, d - 1.0 - (s.x - 0.5) * 0.28);
	float k_stone = smoothstep(-0.05, 0.05, d - 1.97 - (c.x - 0.4) * 0.16);
	vec3 gr = mix(grass_a, grass_b, clamp(big.y * 0.9 + g.y * 0.35 - 0.1, 0.0, 1.0)) * (0.55 + g.x * 0.6);
	float beach = 1.0 - smoothstep(0.06, 0.22, e + (big.y - 0.5) * 0.25);
	vec3 col = mix(gr, sand * (0.7 + g.y * 0.5), beach);
	float rough = mix(0.95, 0.88, beach);
	n = n_g;
	vec3 so = soil * (0.45 + s.x * 0.75 + (s.y - 0.5) * 0.35);
	so = mix(so, vec3(0.46, 0.43, 0.40) * (0.5 + s.x), smoothstep(0.80, 0.90, s.x) * 0.55);   // kleine Steinchen
	so *= mix(0.72, 1.0, smoothstep(0.0, 0.25, d));                                             // dunkler Humus oben
	vec3 cl = clay * (0.58 + c.x * 0.55 + (c.y - 0.5) * 0.4);
	vec3 st = stone * (0.42 + t.x * 0.75 + (t.y - 0.5) * 0.3);
	col = mix(col, so, k_soil);
	col = mix(col, cl, k_clay);
	col = mix(col, st, k_stone);
	n = normalize(mix(mix(mix(n, n_s, k_soil), n_c, k_clay), n_t, k_stone));
	rough = mix(mix(mix(rough, 0.97, k_soil), 0.72 + c.y * 0.2, k_clay), 0.80 - t.x * 0.15, k_stone);
	float cave = mix(1.0, mix(mix(s.x, c.x + 0.3, k_clay), t.x + 0.2, k_stone), k_soil);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	AO = clamp(0.35 + cave * 0.9, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.45;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float dist = distance(v_pos, aim_pos);
	float ring = smoothstep(0.07, 0.0, abs(dist - aim_size)) + 0.10 * smoothstep(aim_size, aim_size * 0.4, dist);
	vec3 em = violet * ring * aim_on * 1.4;
	if (build_on > 0.0) {
		vec2 q = abs(fract(v_g) - 0.5);
		float line = smoothstep(0.482, 0.498, max(q.x, q.y));
		em += violet * line * 0.55 * build_on * smoothstep(17.0, 6.0, length(VERTEX));
	}
	EMISSION = em;
}
