shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Eine Oberfläche für alle Modelle. UV2.x sagt, woraus das Teil ist.
// 0 Lack, 1 Metall, 2 Holz, 3 Stein und Ziegel, 4 Stoff, 5 Gummi, 6 Blatt, 7 Licht, 8 Glas, 9 Haut
uniform sampler2D t_wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float belt_phase = 0.0;
uniform vec4 ghost : source_color = vec4(0.0);
varying flat float v_id;
varying vec3 v_p;
varying vec3 v_n;
void vertex() {
	v_id = UV2.x;
	v_p = VERTEX;
	v_n = NORMAL;
}
vec4 tri(sampler2D t, vec3 p, vec3 w, out vec3 bend) {
	vec4 x = texture(t, p.zy), y = texture(t, p.xz), z = texture(t, p.xy);
	bend = vec3(0.0, x.g - 0.5, x.r - 0.5) * w.x + vec3(y.r - 0.5, 0.0, y.g - 0.5) * w.y + vec3(z.r - 0.5, z.g - 0.5, 0.0) * w.z;
	return x * w.x + y * w.y + z * w.z;
}
void fragment() {
	int id = int(v_id + 0.5);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize(v_n);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 bw, br;
	vec4 wear = tri(t_wear, v_p * 0.55, w, bw);
	vec4 fine = tri(t_wear, v_p * 2.3, w, br);
	float rough = 0.5;
	float metal = 0.0;
	vec3 bend = bw * 0.10;
	vec3 em = vec3(0.0);
	float spec = 0.5;
	if (id == 0) {
		base *= 0.86 + wear.a * 0.26;
		rough = 0.34 + wear.a * 0.22 + fine.a * 0.08;
	} else if (id == 1) {
		metal = 0.85;
		rough = 0.24 + wear.a * 0.30 + fine.a * 0.10;
		base *= 0.75 + wear.a * 0.35;
	} else if (id == 2) {
		vec4 a = texture(t_wear, vec2(UV.x * 2.2, UV.y * 0.16));
		vec4 b = texture(t_wear, vec2(UV.x * 7.0, UV.y * 0.30));
		float grain = a.a * 0.6 + b.a * 0.4;
		base *= 0.55 + grain * 0.8;
		bend = vec3(a.r - 0.5, 0.0, b.r - 0.5) * 0.5;
		rough = 0.78;
	} else if (id == 3) {
		vec4 r = tri(t_rock, v_p * 0.7, w, br);
		base *= 0.55 + r.b * 0.45 + r.a * 0.30;
		bend = br * 1.1;
		rough = 0.92;
	} else if (id == 4) {
		vec2 t = vec2(dot(v_p, vec3(70.0, 0.0, 55.0)), v_p.y * 80.0);
		float weave = sin(t.x) * sin(t.y);
		base *= 0.62 + weave * 0.08 + wear.a * 0.16;
		rough = 0.95;
		spec = 0.2;
		RIM = 0.10;
		RIM_TINT = 0.6;
	} else if (id == 5) {
		rough = 0.72 + fine.a * 0.15;
		spec = 0.3;
	} else if (id == 6) {
		base *= 0.7 + wear.a * 0.55;
		rough = 0.72;
		BACKLIGHT = base * 0.55;
	} else if (id == 7) {
		em = base * 2.6;
		rough = 0.6;
	} else if (id == 8) {
		rough = 0.05;
		metal = 0.15;
		spec = 0.9;
	} else if (id == 10) {
		// laufendes Förderband: Gummi mit Rippen und Pfeilen, UV.y läuft in Fahrtrichtung
		float along = UV.y - belt_phase;
		float rib = smoothstep(0.30, 0.5, abs(fract(along * 9.0) - 0.5));
		float v = abs(fract(along * 1.0 + abs(UV.x) * 0.55) - 0.5);
		float arrow = smoothstep(0.065, 0.045, v) * smoothstep(0.26, 0.23, abs(UV.x));
		base = mix(vec3(0.030, 0.031, 0.045) * (0.7 + rib * 0.7), vec3(0.22, 0.09, 0.42), arrow * 0.9);
		em = vec3(0.45, 0.18, 0.9) * arrow * 0.30;
		rough = 0.8 - rib * 0.2;
		spec = 0.3;
	} else if (id == 9) {
		rough = 0.55;
		base *= 0.95 + wear.a * 0.1;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = em;
	n = normalize(n + bend);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	if (ghost.a > 0.0) {
		ALBEDO = mix(base, ghost.rgb, 0.6);
		EMISSION = ghost.rgb * 0.45;
	}
}
