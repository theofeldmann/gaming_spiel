shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Die Erde. Höhe und Loch stehen je Feld in einer Textur, die Grafikkarte verbiegt damit die Kugel.
uniform sampler2D fields : filter_nearest, repeat_disable;
uniform float radius = 84.0;
uniform vec3 aim_pos = vec3(0.0);
uniform float aim_on = 0.0;
uniform vec3 aim_color : source_color = vec3(0.75, 0.48, 1.0);
uniform vec3 grass_a : source_color = vec3(0.16, 0.56, 0.33);
uniform vec3 grass_b : source_color = vec3(0.24, 0.69, 0.37);
uniform vec3 sand : source_color = vec3(0.85, 0.76, 0.52);
uniform vec3 soil : source_color = vec3(0.60, 0.34, 0.20);
uniform vec3 clay : source_color = vec3(0.88, 0.50, 0.29);
uniform vec3 stone : source_color = vec3(0.50, 0.55, 0.72);
uniform vec3 water_a : source_color = vec3(0.09, 0.40, 0.72);
uniform vec3 water_b : source_color = vec3(0.13, 0.53, 0.86);
varying float v_dug;
varying float v_elev;
varying flat float v_rnd;
varying vec3 v_world;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
vec2 cell(ivec2 p) { return texelFetch(fields, p, 0).rg; }

void vertex() {
	vec2 g = UV - 0.5;
	ivec2 i = ivec2(floor(g));
	vec2 f = g - floor(g);
	ivec2 b = ivec2(int(UV2.x + 0.5) * 82 + 1, 1) + i;
	vec2 s = mix(mix(cell(b), cell(b + ivec2(1, 0)), f.x), mix(cell(b + ivec2(0, 1)), cell(b + ivec2(1, 1)), f.x), f.y);
	v_dug = s.x;
	v_elev = s.y;
	vec3 d = normalize(VERTEX);
	float r = hash(floor(d * 900.0));
	float rough = (r - 0.5) * 0.12 * clamp(s.x * 2.0, 0.0, 1.0);
	if (s.y < -0.3) { rough = sin(TIME * 0.9 + d.x * 90.0 + d.y * 70.0) * 0.08; }
	VERTEX = d * (radius + s.y - s.x + rough);
	NORMAL = d;
	v_rnd = r;
	v_world = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VERTEX) > 0.0) { n = -n; }
	NORMAL = n;
	vec3 c;
	if (v_elev < -0.3) {
		c = mix(water_a, water_b, v_rnd);
	} else if (v_dug < 0.012) {
		c = v_elev < 0.10 ? sand : mix(grass_a, grass_b, v_rnd * 0.55 + clamp(v_elev * 0.25, 0.0, 0.45));
	} else if (v_dug < 1.0) {
		c = soil * (0.88 + v_rnd * 0.24);
	} else if (v_dug < 1.96) {
		c = clay * (0.86 + v_rnd * 0.22);
	} else {
		c = stone * (0.82 + v_rnd * 0.26);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	float dist = distance(v_world, aim_pos);
	float ring = smoothstep(0.10, 0.04, abs(dist - 0.62)) * aim_on;
	EMISSION = aim_color * ring * 0.9;
}
