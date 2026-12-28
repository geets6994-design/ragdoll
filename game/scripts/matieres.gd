class_name Matieres
## Matieres du decor : photos Poly Haven, 1 repetition = "m" metres.
static var c := {}
const T := {"sol_entrepot": ["concrete_floor_worn_001", 3.0], "brique": ["brick_wall_001", 2.2], "tole": ["box_profile_metal_sheet", 2.0],
	"tole_toit": ["box_profile_metal_sheet", 2.0], "rideau": ["box_profile_metal_sheet", 1.4], "beton_clair": ["concrete_wall_007", 2.5],
	"plancher": ["wood_planks", 2.0], "tole_larmee": ["metal_plate", 1.0], "asphalte": ["asphalt_02", 4.0], "trottoir": ["concrete_pavement", 2.4],
	"gravier": ["gravel_concrete", 2.5], "zinc": ["rusty_metal_02", 2.5], "crepi": ["painted_plaster_wall", 2.5], "terre_cuite": ["plastered_wall_04", 1.0], "bois_fonce": ["wood_planks", 1.6], "tapis": ["quatrefoil_jacquard_fabric", 0.8], "herbe": ["aerial_grass_rock", 30.0]}
const U := {"acier": [Color(0.13, 0.15, 0.17), 0.5, 0.7], "acier_jaune": [Color(0.72, 0.48, 0.05), 0.45, 0.2], "peinture_jaune": [Color(0.66, 0.47, 0.08), 0.75, 0.0],
	"peinture_blanche": [Color(0.72, 0.72, 0.7), 0.8, 0.0], "porte": [Color(0.16, 0.22, 0.2), 0.45, 0.3], "toile": [Color(0.32, 0.07, 0.06), 0.95, 0.0],
	"jupe": [Color(0.05, 0.07, 0.16), 0.9, 0.0], "coin_rouge": [Color(0.5, 0.03, 0.03), 0.45, 0.0], "coin_bleu": [Color(0.03, 0.08, 0.42), 0.45, 0.0], "corde_r": [Color(0.6, 0.05, 0.04), 0.7, 0.0], "corde_b": [Color(0.78, 0.78, 0.76), 0.7, 0.0],
	"benne": [Color(0.05, 0.16, 0.12), 0.55, 0.3], "benne_c": [Color(0.02, 0.02, 0.02), 0.6, 0.0], "noir": [Color(0.03, 0.03, 0.03), 0.8, 0.0], "toile_noire": [Color(0.02, 0.02, 0.022), 0.75, 0.0], "avion_ext": [Color(0.62, 0.65, 0.68), 0.35, 0.55], "avion_int": [Color(0.3, 0.33, 0.3), 0.6, 0.3], "sac": [Color(0.08, 0.1, 0.08), 0.85, 0.0], "sac2": [Color(0.55, 0.16, 0.06), 0.8, 0.0],
	"alu": [Color(0.62, 0.64, 0.66), 0.38, 0.9], "neon_blanc": [Color(1, 1, 1), 0.5, 0.0], "feu_vert": [Color(0.1, 1.0, 0.3), 0.5, 0.0], "fer": [Color(0.035, 0.035, 0.04), 0.42, 0.8]}

static func tex(n: String, s: String) -> Texture2D:
	var p := "res://assets/textures/%s_%s.jpg" % [n, s]
	return load(p) if ResourceLoader.exists(p) else null

static func verre() -> StandardMaterial3D:
	if not c.has("_verre"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.72, 0.86, 0.84, 0.2)
		m.roughness = 0.04
		m.metallic_specular = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.rim_enabled = true
		m.rim = 0.35
		c["_verre"] = m
	return c["_verre"]

static func de(n: String) -> Material:
	if n == "verre_toit": return verre()
	if c.has(n): return c[n]
	if n in ["asphalte_mouille", "trottoir_mouille"]:
		var w := ShaderMaterial.new(); w.shader = load("res://scripts/mouille.gdshader")
		var t0 := "asphalt_04" if n == "asphalte_mouille" else "concrete_pavement"
		w.set_shader_parameter("couleur", tex(t0, "diff")); w.set_shader_parameter("relief", tex(t0, "nor")); w.set_shader_parameter("arm", tex(t0, "arm"))
		w.set_shader_parameter("rep", 4.0 if n == "asphalte_mouille" else 2.4); w.set_shader_parameter("flaques", 0.5 if n == "asphalte_mouille" else 0.36)
		var x := Eau.bruit_normal(0.018, 0.0); x.normalize = true; w.set_shader_parameter("creux", x)
		c[n] = w; return w
	if n == "grillage":
		var g := StandardMaterial3D.new()
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64: for x in 64:
			var q := minf(absf(fposmod(x + y, 32.0) - 16.0), absf(fposmod(x - y + 64, 32.0) - 16.0))
			im.set_pixel(x, y, Color(0.62, 0.64, 0.65, 1.0 if q < 1.6 else 0.0))
		im.generate_mipmaps()
		g.albedo_texture = ImageTexture.create_from_image(im); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; g.alpha_scissor_threshold = 0.35
		g.uv1_scale = Vector3(8, 8, 8); g.cull_mode = BaseMaterial3D.CULL_DISABLED; g.metallic = 0.6; g.roughness = 0.5
		c[n] = g; return g
	var m := StandardMaterial3D.new()
	if T.has(n):
		var t: String = T[n][0]
		m.albedo_texture = tex(t, "diff")
		m.normal_enabled = true
		m.normal_texture = tex(t, "nor")
		var arm := tex(t, "arm")
		if arm:
			m.ao_enabled = true
			m.ao_texture = arm
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.roughness_texture = arm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.metallic = 1.0
			m.metallic_texture = arm
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		else: m.roughness = 0.95
		m.uv1_scale = Vector3.ONE / float(T[n][1])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if n == "rideau": m.albedo_color = Color(0.42, 0.55, 0.62)
		if n == "tole_toit": m.albedo_color = Color(0.7, 0.72, 0.74)
		if n == "herbe": m.albedo_color = Color(0.72, 0.92, 0.55)
		if n == "zinc": m.albedo_color = Color(0.62, 0.66, 0.7)
		if n in ["tole", "tole_toit"]: m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		var u: Array = U.get(n, [Color(0.5, 0.49, 0.46), 0.9, 0.0])
		m.albedo_color = u[0]; m.roughness = u[1]; m.metallic = u[2]
		if n in ["neon_blanc", "feu_vert"]: m.emission_enabled = true; m.emission = u[0]; m.emission_energy_multiplier = 3.5
	c[n] = m
	return m
