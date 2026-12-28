shader_type spatial;
// sol sous la pluie : flaques dans les creux, ronds des gouttes, reflets
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D creux : filter_linear_mipmap, repeat_enable;
uniform float rep = 4.0;
uniform float flaques = 0.5;
uniform float pluie = 1.0;
uniform float temps = 0.0;
varying vec3 monde; varying vec3 nm;
void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 gouttes(vec2 p, float e, float dec) {
	// ronds concentriques, un par case, decales dans le temps
	vec2 c = floor(p * e), f = fract(p * e); float k = h1(c + dec);
	float t = fract(temps * (0.9 + 0.5 * k) + k * 7.0); vec2 o = vec2(h1(c + 3.1 + floor(temps * (0.9 + 0.5 * k) + k * 7.0)), h1(c + 9.7)) * 0.6 + 0.2;
	vec2 d = f - o; float r = length(d);
	float w = sin((r - t * 0.42) * 62.0) * smoothstep(0.09, 0.0, abs(r - t * 0.42)) * (1.0 - t) * (1.0 - t);
	return r > 0.001 ? d / r * w : vec2(0.0);
}
void fragment() {
	vec2 uv = monde.xz / rep;
	if (abs(nm.y) < 0.5) uv = (abs(nm.x) > 0.5 ? monde.zy : monde.xy) / rep;
	vec3 c = texture(couleur, uv).rgb; vec3 a = texture(arm, uv).rgb;
	float b = texture(creux, monde.xz * 0.043).r * 0.65 + texture(creux, monde.xz * 0.19 + 0.3).r * 0.35;
	float eau = smoothstep(1.0 - flaques, 1.0 - flaques + 0.16, b - (a.g - 0.5) * 0.12) * step(0.7, nm.y);
	float film = 0.8;
	ALBEDO = c * mix(0.5, 0.22, eau);
	ROUGHNESS = mix(mix(a.g, 0.17, film), 0.02, eau);
	SPECULAR = mix(0.55, 0.75, eau); METALLIC = 0.0; AO = a.r;
	vec3 n = texture(relief, uv).rgb * 2.0 - 1.0; n.xy *= mix(0.55, 0.0, eau);
	vec2 g = (gouttes(monde.xz, 3.2, 0.0) + gouttes(monde.xz + 0.37, 5.1, 4.0)) * pluie * mix(0.05, 0.42, eau) * smoothstep(26.0, 4.0, length(VERTEX));
	vec3 w = normalize(vec3(n.x + g.x, 1.0, -n.y + g.y));
	if (abs(nm.y) > 0.5) NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
}
