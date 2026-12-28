shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// t-shirt et bas du jean qui claquent au vent (vent en repere du squelette, m/s)
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec4 teinte : source_color = vec4(1.0);
uniform vec3 vent = vec3(0.0);
uniform float mouille = 0.0;

void vertex() {
	float f = length(vent);
	float k = smoothstep(4.0, 45.0, f);
	if (k > 0.001) {
		// haut : libre vers l'ourlet et les manches ; jean : un peu en bas
		float haut = step(UV.y, 0.42);
		float libre = haut * smoothstep(0.06, 0.38, UV.y) + (1.0 - haut) * smoothstep(0.55, 0.95, UV.y) * 0.35;
		vec3 d = vent / max(f, 0.01);
		float t = TIME * (7.0 + 13.0 * k);
		float o = sin(dot(VERTEX, vec3(17.0, 11.0, 13.0)) - t) * 0.5 + sin(dot(VERTEX, vec3(-23.0, 31.0, 19.0)) - t * 1.7) * 0.3 + sin(dot(VERTEX, vec3(41.0, -29.0, 37.0)) - t * 2.6) * 0.2;
		float abri = 0.35 + 0.65 * smoothstep(-0.4, 0.8, dot(NORMAL, d));   // le cote sous le vent se gonfle
		VERTEX += NORMAL * libre * k * abri * (0.030 + 0.026 * o);
		VERTEX += d * libre * k * abri * (0.028 + 0.012 * o);
		NORMAL = normalize(NORMAL + vec3(cos(dot(VERTEX, vec3(17.0, 11.0, 13.0)) - t), cos(dot(VERTEX, vec3(-23.0, 31.0, 19.0)) - t * 1.7), 0.0) * libre * k * 0.45);
	}
}

void fragment() {
	ALBEDO = texture(couleur, UV).rgb * teinte.rgb * mix(1.0, 0.62, mouille);
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = mix(0.93, 0.42, mouille);
	SPECULAR = 0.25;
}
