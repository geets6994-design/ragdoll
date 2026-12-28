shader_type spatial;
// campagne vue du ciel : parcelles, haies, chemins, bois ; de pres, de la vraie herbe
uniform sampler2D pre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform sampler2D foret : filter_linear, repeat_disable;
varying vec3 m; varying vec3 nm;
void vertex() { m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = NORMAL; }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
void fragment() {
	float d = length(VERTEX); vec2 p = m.xz;
	float g1 = texture(bruit, p * 0.0011).r, g2 = texture(bruit, p * 0.0074 + 0.3).r, g3 = texture(bruit, p * 0.043).r;
	vec3 pres = texture(pre, p * 0.33).rgb * mix(0.75, 1.2, g3) * vec3(0.50, 0.66, 0.36); pres = mix(pres, texture(roche, p * 0.05).rgb * vec3(0.6, 0.75, 0.42), 0.35);
	// parcelles : cellules un peu tordues
	vec2 q = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * p / vec2(210.0, 140.0) + (vec2(g2, g1) - 0.5) * 0.18; vec2 c = floor(q), f = fract(q);
	float a = 9.0, b = 9.0; vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 o = vec2(float(i), float(j)); vec2 k = o + 0.2 + 0.6 * h2(c + o) - f; float e = max(abs(k.x), abs(k.y)); if (e < a) { b = a; a = e; id = c + o; } else if (e < b) b = e; }
	vec2 h = h2(id + 3.7);
	vec3 champ = h.x < 0.3 ? vec3(0.16, 0.21, 0.06) : h.x < 0.5 ? vec3(0.38, 0.32, 0.13) : h.x < 0.65 ? vec3(0.23, 0.16, 0.09) : h.x < 0.82 ? vec3(0.21, 0.27, 0.07) : vec3(0.30, 0.30, 0.10);
	float an = h.y * 6.28; float sill = sin(dot(p, vec2(cos(an), sin(an))) * 1.4) * smoothstep(700.0, 120.0, d);
	champ *= 0.72 * (0.86 + 0.3 * g2 + 0.07 * sill);
	float haie = smoothstep(0.05, 0.02, b - a) * step(0.35, texture(bruit, p * 0.0031 + 0.7).r);
	champ = mix(champ, vec3(0.045, 0.07, 0.025), haie * 0.85);
	float bois = smoothstep(0.35, 0.65, texture(foret, (p + 3600.0) / 7200.0).r + (g3 - 0.5) * 0.3 + (g2 - 0.5) * 0.3) * step(length(p), 3500.0); champ = mix(champ, vec3(0.04, 0.065, 0.022) * (0.7 + 0.8 * g3), bois);
	vec3 col = mix(pres, champ, smoothstep(60.0, 420.0, d) * smoothstep(70.0, 160.0, length(p)));
	ALBEDO = col; ROUGHNESS = 0.96; SPECULAR = 0.15;
	vec3 r = texture(relief, p * 0.33).rgb * 2.0 - 1.0; r.xy *= smoothstep(60.0, 4.0, d) * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normalize(nm) + vec3(r.x, 0.0, -r.y)), 0.0)).xyz);
}
