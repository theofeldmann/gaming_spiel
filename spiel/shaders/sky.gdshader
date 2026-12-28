shader_type sky;
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform vec3 moon = vec3(0.4, 0.5, 0.7);
uniform vec3 band = vec3(0.6, 0.5, -0.6);
uniform vec3 low : source_color = vec3(0.20, 0.23, 0.46);
uniform vec3 mid : source_color = vec3(0.075, 0.095, 0.26);
uniform vec3 high : source_color = vec3(0.016, 0.022, 0.085);
uniform float space = 0.0;
float hash(vec3 p) { p = fract(p * 0.3183099 + vec3(0.1, 0.23, 0.37)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += noise(p) * a; p = p * 2.03 + 1.7; a *= 0.5; } return s; }
float stars(vec3 d, float scale, float cut, out float tint) {
	vec3 p = d * scale, i = floor(p);
	float r = hash(i);
	tint = hash(i + 5.0);
	if (r < cut) { return 0.0; }
	vec3 o = vec3(hash(i + 1.0), hash(i + 2.0), hash(i + 3.0)) * 0.6 + 0.2;
	float l = length(p - i - o);
	float s = 0.10 + 0.14 * pow(hash(i + 4.0), 3.0);
	return smoothstep(s, 0.0, l) * (0.35 + 0.9 * hash(i + 7.0)) * (0.8 + 0.2 * sin(TIME * (1.0 + tint * 3.0) + tint * 40.0));
}
void sky() {
	vec3 d = EYEDIR;
	float h = dot(d, up);
	vec3 c = mix(low, mid, smoothstep(-0.05, 0.22, h));
	c = mix(c, high, smoothstep(0.15, 0.85, h));
	c = mix(c, high * 0.55, space);
	if (!AT_CUBEMAP_PASS) {
		float clear = mix(smoothstep(-0.02, 0.35, h), 1.0, space);
		float b = dot(d, normalize(band));
		float milk = exp(-b * b * 14.0);
		float f = fbm(d * 3.2 + 4.0);
		float dust = smoothstep(0.42, 0.68, fbm(d * 7.0 + 11.0)) * milk;
		vec3 neb = mix(vec3(0.16, 0.13, 0.42), vec3(0.50, 0.24, 0.60), smoothstep(0.35, 0.7, f)) * milk * f * f * 1.1;
		c += neb * clear * (1.0 - dust * 0.75);
		float t1, t2, t3;
		float s = stars(d, 70.0, 0.972, t1) * 2.4 + stars(d, 150.0, 0.978, t2) * 1.5 + stars(d, 260.0, 0.985 - milk * 0.05, t3) * 0.9;
		c += mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.70), t1) * s * clear * 1.3;
		// der Mond, von dem später noch die Rede ist
		vec3 m = normalize(moon);
		float md = acos(clamp(dot(d, m), -1.0, 1.0));
		float R = 0.060;
		if (md < R) {
			vec3 x = normalize(cross(m, up + 0.01)), y = cross(x, m);
			vec2 q = vec2(dot(d, x), dot(d, y)) / R;
			vec3 mn = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
			float cr = fbm(mn * 3.0 + 2.0) * 0.6 + smoothstep(0.55, 0.75, noise(mn * 6.0)) * 0.25;
			float lit = clamp(dot(mn, normalize(vec3(-0.5, 0.35, 0.75))), 0.0, 1.0);
			c = mix(c, vec3(1.0, 0.95, 0.86) * (1.15 - cr * 0.85) * (0.08 + lit * 1.25), smoothstep(R, R * 0.97, md));
		}
		c += vec3(0.42, 0.40, 0.62) * exp(-md * 9.0) * 0.32 * (1.0 - space * 0.6);
	}
	COLOR = c;
}
