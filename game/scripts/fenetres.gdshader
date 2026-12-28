shader_type spatial;
// vitres d'immeuble la nuit : une piece par travee, eteinte ou allumee, avec rideaux et plafonnier
uniform float allume = 0.3;
varying vec3 l; varying vec3 o; varying vec3 nl; varying vec3 vl;
float h1(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void vertex() { l = VERTEX; o = MODEL_MATRIX[3].xyz; nl = NORMAL; vl = VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	bool face = abs(nl.z) > abs(nl.x);
	float u = face ? l.x : l.z; float s = face ? sign(nl.z) : 2.0 * sign(nl.x);
	vec3 id = vec3(floor(u / 3.0), s * 7.0, floor(o.x * 3.1 + o.y * 1.7 + o.z * 5.3));
	float a = h1(id), b = h1(id + 5.0), c = h1(id + 11.0);
	ALBEDO = vec3(0.015, 0.02, 0.028); METALLIC = 0.0; ROUGHNESS = 0.06; SPECULAR = 0.9;
	if (a < allume) {
		// une fausse piece : on suit le regard jusqu'au mur du fond, au plafond ou au sol
		vec3 d = normalize(vl); float dn = max(0.05, abs(face ? d.z : d.x)); float du = (face ? d.x : d.z) / dn; float dv = d.y / dn;
		vec2 p = vec2(fract(u / 3.0) * 3.0, l.y); float t = 3.4;
		float tc = dv > 0.0 ? (2.75 - p.y) / dv : 99.0; float ts = dv < 0.0 ? -p.y / dv : 99.0; float tm = du > 0.0 ? (3.0 - p.x) / du : du < 0.0 ? -p.x / du : 99.0;
		float q = min(t, min(tc, min(ts, tm))); vec2 e = p + vec2(du, dv) * q;
		float lum = 0.35 + 0.65 / (1.0 + 0.55 * dot(vec3(e, q) - vec3(1.5, 2.3, 1.8), vec3(e, q) - vec3(1.5, 2.3, 1.8)));
		vec3 mur = mix(vec3(0.75, 0.62, 0.45), vec3(0.55, 0.6, 0.55), b); if (q == tc) mur = vec3(0.9, 0.85, 0.75); if (q == ts) mur = vec3(0.28, 0.17, 0.09);
		if (q == t) { float cadre = step(abs(e.x - 0.8 - b), 0.35) * step(abs(e.y - 1.7), 0.25); mur = mix(mur, vec3(0.12, 0.14, 0.2), cadre); float meuble = step(e.y, 0.6 + 0.8 * step(0.5, c)) * step(abs(e.x - 1.9 + c), 0.6); mur = mix(mur, vec3(0.14, 0.08, 0.04), meuble); }
		vec3 teinte = b < 0.18 ? vec3(0.35, 0.55, 1.0) : mix(vec3(1.0, 0.62, 0.28), vec3(1.0, 0.8, 0.55), c);
		vec3 k = mur * lum * teinte * mix(0.7, 1.9, c);
		float w = 0.5 + 0.5 * sin(u * 46.0 + sin(u * 9.0) * 2.0);
		float rideau = smoothstep(0.02, 0.0, min(fract(u / 3.0 + 0.0), 1.0 - fract(u / 3.0)) - 0.24 * b);
		if (c > 0.72) rideau = 1.0;
		k = mix(k, teinte * vec3(0.75, 0.66, 0.55) * mix(0.35, 0.75, w) * 0.8, rideau * 0.92);
		EMISSION = k * 0.9;
	}
}
