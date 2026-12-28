shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;
// meches : couleur par meche, racines sombres, reflet etire le long du cheveu
uniform sampler2D brins : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(0.13, 0.085, 0.055);
uniform float mouille = 0.0;
varying float hasard;
varying float bout;
void vertex() { hasard = COLOR.r; bout = 1.0 - UV.y; }
void fragment() {
	vec4 t = texture(brins, UV);
	ALBEDO = teinte * (0.35 + 0.85 * t.r) * (0.75 + 0.55 * hasard) * mix(0.35, 1.2, smoothstep(0.0, 0.8, bout)) * mix(1.0, 0.5, mouille);
	ALPHA = t.a * smoothstep(1.0, 0.82, bout);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(brins, 0));
	ROUGHNESS = mix(0.62, 0.22, mouille);
	SPECULAR = 0.07;
	ANISOTROPY = 0.7;
	ANISOTROPY_FLOW = vec2(0.0, 1.0);
	AO = mix(0.5, 1.0, smoothstep(0.0, 0.6, bout)); AO_LIGHT_AFFECT = 0.4;
	BACKLIGHT = teinte * 0.5;
}
