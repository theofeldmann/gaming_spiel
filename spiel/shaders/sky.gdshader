shader_type sky;
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform vec3 low : source_color = vec3(0.19, 0.27, 0.53);
uniform vec3 high : source_color = vec3(0.045, 0.075, 0.21);
uniform float space = 0.0;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void sky() {
	float h = dot(EYEDIR, up);
	vec3 c = mix(low, high, smoothstep(-0.25, 0.55, h));
	c = mix(c, mix(low, high, 0.75), space);
	vec3 p = EYEDIR * 90.0;
	vec3 i = floor(p);
	float r = hash(i);
	if (r > 0.991) {
		vec3 o = vec3(hash(i + 1.0), hash(i + 2.0), hash(i + 3.0)) * 0.6 + 0.2;
		float d = length(p - i - o);
		float size = 0.05 + 0.12 * hash(i + 4.0);
		c += vec3(0.85, 0.88, 1.0) * smoothstep(size, size * 0.4, d) * (0.5 + 0.5 * hash(i + 5.0));
	}
	COLOR = c;
}
