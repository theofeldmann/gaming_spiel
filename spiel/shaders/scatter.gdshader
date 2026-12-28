shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Gras und Kiesel: jedes Stück sucht sich selbst seine Höhe und verschwindet, wo gegraben wurde
#include "grid.gdshaderinc"
uniform bool grass = true;
uniform vec3 eye = vec3(0.0);
uniform float reach = 26.0;
uniform float side = 26.0;                  // Büschel je Kante eines Stücks
instance uniform vec3 chunk = vec3(0.0);
uniform vec3 low : source_color = vec3(0.05, 0.14, 0.055);
uniform vec3 high : source_color = vec3(0.38, 0.60, 0.20);
varying vec3 v_col;
varying vec3 v_up;
varying float v_h;
float h1(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void vertex() {
	int n = int(side);
	vec2 cell = vec2(float(INSTANCE_ID % n), float(INSTANCE_ID / n));
	vec3 key = vec3(chunk.yz * 7.0 + cell, chunk.x * 11.0 + (grass ? 0.0 : 5.0));
	vec2 g = chunk.yz + (cell + vec2(h1(key), h1(key.yzx + 3.3))) / side * 5.0;
	int f = int(chunk.x + 0.5);
	vec3 d = dir_of(f, g);
	vec2 s = field(f, g);
	vec3 root = d * radius;
	float rnd = h1(key.zxy + 7.7);
	float turn = h1(key + 13.1) * 6.2831853;
	vec3 e1 = normalize(cross(d, vec3(0.31, 0.77, 0.21)));
	vec3 e2 = cross(d, e1);
	vec3 bx = e1 * cos(turn) + e2 * sin(turn);
	mat3 m = mat3(bx, d, cross(bx, d));
	float dist = distance(root, eye);
	float size = smoothstep(reach, reach * 0.6, dist + rnd * 5.0);
	vec3 local = m * VERTEX * (0.65 + 0.6 * h1(key.yxz + 1.9));
	v_h = UV.y;
	if (grass) {
		size *= 1.0 - smoothstep(0.002, 0.012, s.x);
		size *= smoothstep(0.10, 0.22, s.y);
		float wind = sin(TIME * 1.4 + root.x * 0.5 + root.y * 0.4) + 0.5 * sin(TIME * 3.1 + root.z * 1.3 + rnd * 6.0);
		local += e1 * wind * 0.045 * UV.y * UV.y;
		// vor den Füßen zur Seite biegen
		vec3 away = root - eye;
		away -= d * dot(away, d);
		local += normalize(away + 0.001) * smoothstep(0.7, 0.1, length(away)) * UV.y * 0.18;
		v_col = mix(low, high, clamp(UV.y * 0.85 + (rnd - 0.5) * 0.3, 0.0, 1.0));
		v_col = mix(v_col, vec3(0.42, 0.44, 0.17), step(0.86, rnd) * 0.6 * UV.y);
	} else {
		vec3 c = s.x < 0.012 ? vec3(0.17, 0.18, 0.20) : (s.x < 1.0 ? vec3(0.13, 0.075, 0.045) : (s.x < 1.97 ? vec3(0.40, 0.15, 0.065) : vec3(0.17, 0.18, 0.24)));
		v_col = c * (0.7 + rnd * 0.7);
		size *= s.y < -0.3 ? 0.0 : 1.0;
	}
	VERTEX = d * (radius + s.y - s.x - 0.01) + local * size;
	v_up = (VIEW_MATRIX * vec4(d, 0.0)).xyz;
	NORMAL = grass ? d : m * NORMAL;
}
void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = 0.9;
	if (grass) {
		NORMAL = normalize(v_up + NORMAL * 0.25);
		AO = mix(0.35, 1.0, v_h);
		AO_LIGHT_AFFECT = 0.7;
		BACKLIGHT = v_col * 0.35;
	}
}
