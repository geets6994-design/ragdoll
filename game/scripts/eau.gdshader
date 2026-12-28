shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx, diffuse_lambert;
// eau : houle, clapotis, refraction, absorption, reflets d'ecran, ecume et ronds
uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D rides : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mousse : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float temps = 0.0;
uniform float houle = 1.0;
uniform float clapot = 0.35;
uniform float grain = 0.25;
uniform vec3 absorbe = vec3(0.45, 0.12, 0.09);
uniform vec3 fond : source_color = vec3(0.02, 0.10, 0.12);
uniform float ecume = 1.0;
uniform vec4 ronds[12];      // x, z, age, force
uniform int pas_reflet = 22;
varying vec3 monde;
varying float crete;

vec3 vague(vec2 p, vec2 d, float l, float a, float v, inout vec3 dx, inout vec3 dz) {
	float k = 6.28318 / l; float f = k * dot(d, p) - v * temps;
	float s = sin(f), c = cos(f);
	dx += vec3(-d.x * d.x * a * k * s, d.x * a * k * c, -d.x * d.y * a * k * s);
	dz += vec3(-d.x * d.y * a * k * s, d.y * a * k * c, -d.y * d.y * a * k * s);
	return vec3(d.x * a * c, a * s, d.y * a * c);
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dx = vec3(1.0, 0.0, 0.0), dz = vec3(0.0, 0.0, 1.0);
	vec3 o = vec3(0.0);
	if (houle > 0.001) {
		float h = houle * smoothstep(125.0, 60.0, distance(monde.xz, CAMERA_POSITION_WORLD.xz));
		o += vague(monde.xz, vec2(0.80, 0.60), 23.0, 0.34 * h, 1.63, dx, dz);
		o += vague(monde.xz, vec2(-0.32, 0.947), 13.0, 0.17 * h, 2.17, dx, dz);
		o += vague(monde.xz, vec2(0.98, -0.199), 7.3, 0.085 * h, 2.90, dx, dz);
		o += vague(monde.xz, vec2(0.45, 0.893), 4.1, 0.045 * h, 3.87, dx, dz);
	}
	for (int i = 0; i < 12; i++) {
		vec4 q = ronds[i];
		if (q.w <= 0.0) continue;
		vec2 e = monde.xz - q.xy; float r = length(e);
		float fr = q.z * 2.1;
		float env = exp(-abs(r - fr * 0.7) * 1.5) * exp(-q.z * 1.1) * smoothstep(0.0, 0.15, q.z) * q.w;
		float ph = (r - fr) * 6.5;
		o.y += sin(ph) * env * 0.16;
		vec2 g = (r > 0.01 ? e / r : vec2(0.0)) * cos(ph) * 6.5 * env * 0.16;
		dx.y += g.x; dz.y += g.y;
	}
	crete = o.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(monde + o, 1.0)).xyz;
	monde += o;
	NORMAL = normalize(cross(dz, dx));
}

float bruit(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

vec3 vue(vec2 uv, float d, mat4 ip) { vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0); return v.xyz / v.w; }

void fragment() {
	// petites rides : deux nappes qui se croisent
	vec2 p = monde.xz;
	vec3 r1 = texture(rides, p * 0.23 + temps * vec2(0.021, 0.013)).xyz * 2.0 - 1.0;
	vec3 r2 = texture(rides, p * 0.61 - temps * vec2(0.017, 0.031)).xyz * 2.0 - 1.0;
	vec3 r3 = texture(rides, p * 0.047 + temps * vec2(-0.006, 0.008)).xyz * 2.0 - 1.0;
	vec2 r = (r1.xy * 0.5 + r2.xy * 0.4 + r3.xy * 0.7) * clapot;
	float dist = length(VERTEX);
	r *= mix(1.0, 0.35, smoothstep(20.0, 220.0, dist));
	// au large : la houle n'est plus qu'une texture
	r += (texture(rides, p * 0.011 + temps * vec2(0.004, 0.003)).xy * 2.0 - 1.0) * 0.5 * houle * smoothstep(60.0, 140.0, dist) * smoothstep(1800.0, 300.0, dist);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (!FRONT_FACING) nw = -nw;
	nw = normalize(nw + vec3(r.x, 0.0, r.y));
	if (!FRONT_FACING) nw = -nw;
	vec3 n = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = n;
	// epaisseur d'eau derriere la surface
	float d0 = texture(profondeur, SCREEN_UV).r;
	float ep0 = max(0.0, -vue(SCREEN_UV, d0, INV_PROJECTION_MATRIX).z + VERTEX.z);
	vec2 dev = n.xy * 0.055 * clamp(ep0 * 0.8, 0.0, 1.0) / max(1.0, dist * 0.16);
	vec2 uv = clamp(SCREEN_UV + dev, 0.001, 0.999);
	float d1 = texture(profondeur, uv).r;
	float ep = -vue(uv, d1, INV_PROJECTION_MATRIX).z + VERTEX.z;
	if (ep < 0.0) { uv = SCREEN_UV; ep = ep0; }
	vec3 dessous = textureLod(ecran, uv, clamp(ep * 0.35, 0.0, 2.2)).rgb;
	vec3 v = normalize(-VERTEX);
	float cosv = clamp(abs(dot(n, v)), 0.0, 1.0);
	if (FRONT_FACING) {
		vec3 tr = exp(-absorbe * ep * 1.25);
		float jour = 0.35 + 0.65 * clamp(nw.y, 0.0, 1.0);
		vec3 corps = dessous * tr + fond * jour * (1.0 - tr);
		// lumiere qui traverse les cretes
		corps += fond * 1.6 * smoothstep(0.12, 0.6, crete) * pow(1.0 - cosv, 2.0);
		float fr = 0.02 + 0.98 * pow(1.0 - cosv, 5.0);
		// reflets : on suit le rayon dans l'image
		vec3 R = reflect(-v, n);
		vec3 ref = vec3(0.0); float touche = 0.0;
		if (pas_reflet > 0 && fr > 0.03) {
			float lg = max(0.35, dist * 0.07); vec3 q = VERTEX + n * 0.02 + R * lg * bruit(FRAGCOORD.xy);
			for (int i = 0; i < pas_reflet; i++) {
				q += R * lg; lg *= 1.18;
				vec4 c = PROJECTION_MATRIX * vec4(q, 1.0); vec2 s = c.xy / c.w * 0.5 + 0.5;
				if (s.x < 0.0 || s.x > 1.0 || s.y < 0.0 || s.y > 1.0 || c.w <= 0.0) break;
				float dz = texture(profondeur, s).r;
				float e = -q.z + vue(s, dz, INV_PROJECTION_MATRIX).z;
				if (dz > 0.0000001 && e > 0.0 && e < lg * 1.6 + 0.3) {
					vec2 bo = smoothstep(vec2(0.0), vec2(0.12), s) * smoothstep(vec2(0.0), vec2(0.12), 1.0 - s);
					touche = bo.x * bo.y; ref = textureLod(ecran, s, 1.0).rgb; break;
				}
			}
		}
		// ecume au bord, sur les cretes et autour des chocs
		float m = texture(mousse, p * 0.31 + r * 0.4 + temps * 0.01).r * 0.6 + texture(mousse, p * 0.83 - temps * 0.017).r * 0.4;
		float bord = 1.0 - smoothstep(0.0, 0.55, ep0);
		float ec = bord * 0.85 + smoothstep(0.42, 0.75, crete / max(houle, 0.3)) * 0.55 * step(0.01, houle);
		for (int i = 0; i < 12; i++) {
			vec4 k = ronds[i]; if (k.w <= 0.05) continue;
			float rr = distance(p, k.xy);
			ec += k.w * exp(-k.z * 0.75) * (1.0 - smoothstep(0.1 + k.z * 0.35, 0.45 + k.z * 0.8, rr)) * 0.62;
		}
		ec = clamp(smoothstep(1.0 - ec, 1.25 - ec * 0.6, m + 0.25), 0.0, 1.0) * ecume;
		ALBEDO = vec3(0.86, 0.9, 0.92) * ec;
		EMISSION = mix(corps * (1.0 - fr), ref * fr + corps * (1.0 - fr), 1.0) * (1.0 - ec);
		SPECULAR = 0.5 * (1.0 - touche * 0.92);
		ROUGHNESS = mix(0.035 + clapot * 0.05, 0.9, ec);
	} else {
		// vu du dessous : fenetre de Snell, puis reflet du fond
		float crit = smoothstep(0.60, 0.72, cosv);
		vec3 ciel = textureLod(ecran, clamp(SCREEN_UV + n.xy * 0.09, 0.001, 0.999), 1.0).rgb;
		ALBEDO = vec3(0.0); EMISSION = mix(fond * 1.5, ciel, crit); SPECULAR = 0.1; ROUGHNESS = 0.25;
	}
	METALLIC = 0.0;
}
