shader_type spatial;
// carrelage de piscine : mouille au bord, caustiques sous l'eau
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 teinte : source_color = vec4(1.0);
uniform bool a_tex = true;
uniform float niveau = 0.0;
uniform float temps = 0.0;
varying vec3 monde; varying vec3 nm;
void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
float caus(vec2 p) {
	// tissage de sinus replies : le motif des reflets au fond d'un bassin
	vec2 i = p; float c = 1.0;
	for (int n = 0; n < 4; n++) {
		float t = temps * 0.85 * (1.0 - 3.2 / float(n + 1));
		i = p + vec2(cos(t - i.x) + sin(t + i.y), sin(t - i.y) + cos(t + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + t) / 0.0055), p.y / (cos(i.y + t) / 0.0055)));
	}
	c = 1.17 - pow(c / 4.0, 1.4);
	return clamp(pow(abs(c), 8.0), 0.0, 1.6);
}
void fragment() {
	vec3 c = a_tex ? texture(couleur, UV).rgb * teinte.rgb : teinte.rgb;
	float sous = step(monde.y, niveau);
	float humide = smoothstep(niveau + 1.4, niveau, monde.y);
	ALBEDO = c * mix(0.92, 0.8, humide);
	ROUGHNESS = mix(0.34, 0.12, humide * (1.0 - sous));
	SPECULAR = 0.5;
	vec2 q = (abs(nm.y) > 0.5 ? monde.xz : abs(nm.x) > 0.5 ? monde.zy : monde.xy) * 2.3;
	float k = caus(mod(q, 6.28318) - 250.0) * sous;
	EMISSION = c * k * vec3(0.55, 0.85, 0.9) * exp((monde.y - niveau) * 0.16) * 0.55;
}
