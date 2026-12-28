shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// peau : pores, sous-surface, sueur, bleus, et l'onde de choc d'un coup
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float mouille = 0.0;
uniform vec3 onde_p = vec3(0.0);     // repere du squelette
uniform vec3 onde_d = vec3(0.0);
uniform float onde_f = 0.0;          // enfoncement (m)
uniform float onde_t = 9.0;          // temps depuis le coup

void vertex() {
	float r = distance(VERTEX, onde_p);
	float creux = exp(-r * r / 0.0016);
	float vague = sin(r * 95.0 - onde_t * 62.0) * exp(-r * 13.0) * exp(-onde_t * 9.0) * smoothstep(0.0, 0.02, onde_t);
	VERTEX += onde_d * onde_f * creux + NORMAL * vague * 0.0075 * step(onde_t, 0.8) * min(length(onde_d), 1.0);
	NORMAL = normalize(NORMAL + (VERTEX - onde_p) / max(r, 0.01) * vague * 0.9 * step(onde_t, 0.8));
}

void fragment() {
	vec3 c = texture(couleur, UV).rgb;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	ALBEDO = c;
	NORMAL_MAP = texture(pores, UV * 26.0).rgb;
	NORMAL_MAP_DEPTH = 1.1 * (1.0 - mouille * 0.5);
	ROUGHNESS = mix(0.50 - 0.12 * smoothstep(0.35, 0.75, l), 0.16, mouille);
	SPECULAR = mix(0.38, 0.6, mouille);
	SSS_STRENGTH = 0.14;
}
