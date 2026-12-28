// Dieselbe Rechnung wie planet_grid.gd: Richtung <-> Feld, Höhe und Loch aus der Textur
uniform sampler2D fields : filter_nearest, repeat_disable;
uniform float radius = 84.0;
const vec3 FN[6] = vec3[6](vec3(1, 0, 0), vec3(-1, 0, 0), vec3(0, 1, 0), vec3(0, -1, 0), vec3(0, 0, 1), vec3(0, 0, -1));
const vec3 FR[6] = vec3[6](vec3(0, 0, -1), vec3(0, 0, 1), vec3(1, 0, 0), vec3(1, 0, 0), vec3(1, 0, 0), vec3(-1, 0, 0));
const vec3 FU[6] = vec3[6](vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 0, -1), vec3(0, 0, 1), vec3(0, 1, 0), vec3(0, 1, 0));

vec3 dir_of(int f, vec2 g) {
	vec2 a = tan((g / 40.0 - 1.0) * 0.785398163);
	return normalize(FN[f] + FR[f] * a.x + FU[f] * a.y);
}

vec3 to_grid(vec3 d) {
	vec3 a = abs(d);
	int f = a.x >= a.y && a.x >= a.z ? (d.x > 0.0 ? 0 : 1) : (a.y >= a.z ? (d.y > 0.0 ? 2 : 3) : (d.z > 0.0 ? 4 : 5));
	float n = dot(d, FN[f]);
	vec2 q = vec2(atan(dot(d, FR[f]) / n), atan(dot(d, FU[f]) / n));
	return vec3((q * 1.2732395447 + 1.0) * 40.0, float(f));
}

// x = Loch, y = Geländehöhe
vec2 field(int f, vec2 g) {
	g -= 0.5;
	vec2 i = floor(g);
	vec2 w = g - i;
	w = w * w * (3.0 - 2.0 * w);
	ivec2 b = ivec2(f * 82 + 1, 1) + ivec2(i);
	b = clamp(b, ivec2(f * 82, 0), ivec2(f * 82 + 80, 80));
	vec2 r = mix(mix(texelFetch(fields, b, 0).rg, texelFetch(fields, b + ivec2(1, 0), 0).rg, w.x),
		mix(texelFetch(fields, b + ivec2(0, 1), 0).rg, texelFetch(fields, b + ivec2(1, 1), 0).rg, w.x), w.y);
	r.x *= smoothstep(-0.36, 0.08, r.y);      // am Ufer bleibt ein Damm stehen
	return r;
}
