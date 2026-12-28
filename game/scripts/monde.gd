class_name Monde extends Node3D
## Construit une des deux maps.
var nom := ""
var depart := Vector3.ZERO
var cap_depart := 0.0
var soleil: DirectionalLight3D
var env: Environment
var sang: Sang
var objets: Node3D

func construit(n: String) -> void:
	nom = n
	sang = Sang.new(); add_child(sang)
	objets = Node3D.new(); add_child(objets)
	if n == "entrepot": entrepot()
	else: immeuble()
	qualite()
	Reglages.change.connect(qualite)
	Sons.ambiance_de("entrepot" if n == "entrepot" else "vent")

func qualite() -> void:
	var q: int = Reglages.qualite
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	soleil.directional_shadow_max_distance = [28.0, 60.0, 90.0][q]
	env.ssao_enabled = q >= 1
	env.ssil_enabled = q >= 2
	env.glow_enabled = q >= 1
	env.volumetric_fog_enabled = q >= 2 and nom == "entrepot"
	for l in get_tree().get_nodes_in_group("lampes"): l.shadow_enabled = q >= 2

func lumiere(rot: Vector3, e: float, c: Color) -> void:
	soleil = DirectionalLight3D.new()
	soleil.rotation_degrees = rot
	soleil.light_energy = e
	soleil.light_color = c
	soleil.light_angular_distance = 0.5 if not Reglages.mobile else 0.0
	soleil.shadow_enabled = true
	soleil.shadow_blur = 1.1
	soleil.shadow_normal_bias = 1.2
	add_child(soleil)
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var s := Sky.new()
	var p := PanoramaSkyMaterial.new()
	p.panorama = load("res://assets/textures/ciel.hdr")
	s.sky_material = p
	s.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = s
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_radius = 0.9; env.ssao_intensity = 2.2; env.ssao_power = 1.6
	env.ssil_radius = 3.5; env.ssil_intensity = 0.9
	env.glow_intensity = 0.35; env.glow_bloom = 0.02
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.06
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)

func corps_fixe(matiere: String, couche := 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = couche; b.collision_mask = 0
	b.set_meta("matiere", matiere)
	var p := PhysicsMaterial.new()
	p.friction = {"metal": 0.6, "bois": 0.7}.get(matiere, 0.85)
	b.physics_material_override = p
	add_child(b)
	return b

func bloc(b: StaticBody3D, c: Vector3, s: Vector3, r := Vector3.ZERO) -> void:
	var x := CollisionShape3D.new()
	var q := BoxShape3D.new(); q.size = s; x.shape = q
	x.position = c; x.rotation = r
	b.add_child(x)

func decor(n: String) -> void:
	var sc: Node3D = load("res://assets/lieux/%s.glb" % n).instantiate()
	add_child(sc)
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Matieres.de(String(m.name))
		m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		if m.name == "verre_toit": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.name == "tole_toit": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var corps := {}
	for k in JSON.parse_string(FileAccess.get_file_as_string("res://assets/lieux/%s.json" % n)):
		var mat: String = k.get("k", "beton")
		if k.has("rampe"):
			var a := Vector3(k.rampe[0][0], k.rampe[0][1], k.rampe[0][2]); var b := Vector3(k.rampe[1][0], k.rampe[1][1], k.rampe[1][2])
			var r := corps_fixe(mat, 16)
			var d := b - a
			bloc(r, (a + b) * 0.5 - Vector3(-d.y, d.x, 0).normalized() * 0.1, Vector3(d.length(), 0.2, k.w), Vector3(0, 0, atan2(d.y, d.x)))
			continue
		var cle := mat + ("_m" if k.has("marche") else "")
		if not corps.has(cle): corps[cle] = corps_fixe(mat)
		bloc(corps[cle], Vector3(k.c[0], k.c[1], k.c[2]), Vector3(k.s[0], k.s[1], k.s[2]), Vector3(k.get("rx", 0.0), k.get("ry", 0.0), 0))

func pose(t: String, x: float, z: float, y := 0.0, ry := 0.0, fixe := false, couche := Vector3.ZERO) -> Objet:
	var o := Objet.cree(t, fixe)
	objets.add_child(o)
	var h: float = Objet.info(t).taille[1]
	if couche.z != 0.0 or couche.x != 0.0: h = Objet.info(t).taille[0] if couche.z != 0.0 else Objet.info(t).taille[2]
	o.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(ry)) * Basis.from_euler(couche * PI / 180.0), Vector3(x, y + h * 0.5 + 0.004, z))
	if not fixe: o.sleeping = true
	return o

func entrepot() -> void:
	depart = Vector3(-2.2, 0.02, 3.4); cap_depart = PI
	lumiere(Vector3(-52, 38, 0), 5.0, Color(1.0, 0.93, 0.82))
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.86); env.ambient_light_energy = 0.85
	env.tonemap_exposure = 1.3
	env.volumetric_fog_density = 0.012; env.volumetric_fog_length = 40.0
	env.volumetric_fog_ambient_inject = 0.3
	decor("entrepot")
	var pr := ReflectionProbe.new()
	pr.size = Vector3(33, 10, 23); pr.position = Vector3(0, 4.0, 0); pr.origin_offset = Vector3(0, -1.4, 3)
	pr.interior = true; pr.box_projection = true; pr.enable_shadows = true
	pr.ambient_mode = ReflectionProbe.AMBIENT_COLOR; pr.ambient_color = env.ambient_light_color; pr.ambient_color_energy = env.ambient_light_energy
	add_child(pr)
	for x in [-11.0, -3.5, 4.0, 11.5]:
		for z in [-2.5, 6.0]:
			var m := MeshInstance3D.new()
			m.mesh = Objet.maillages("lampe").values()[0]
			m.position = Vector3(x, 6.45, z); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			var l := SpotLight3D.new()
			l.position = Vector3(x, 5.75, z); l.rotation_degrees.x = -90
			l.spot_range = 10.0; l.spot_angle = 62; l.spot_attenuation = 1.2; l.light_energy = 9.0
			l.light_color = Color(1.0, 0.85, 0.66); l.light_size = 0.15
			l.distance_fade_enabled = Reglages.mobile; l.distance_fade_begin = 16
			add_child(l)
			if x in [-3.5, 4.0]: l.add_to_group("lampes")
	# lumiere renvoyee par le sol au soleil
	for p in [Vector3(-9, 1.2, 1), Vector3(0, 1.2, -1), Vector3(9, 1.2, 2)]:
		var o := OmniLight3D.new()
		o.position = p; o.omni_range = 9.0; o.light_energy = 0.9; o.light_color = Color(1, 0.9, 0.78); o.light_specular = 0.0
		add_child(o)
	# coin salon
	pose("canape", -4.2, -1.6); pose("fauteuil", -6.5, -0.1, 0, 78)
	pose("table_basse", -4.2, 0.15, 0, 90); pose("vase", -3.95, 0.15, 0.39)
	pose("table", 0.2, -2.6, 0, 8); pose("tele", 0.2, -2.6, 0.553, 8)
	pose("chaise", 1.7, 0.2, 0, 200); pose("chaise", 2.6, 1.1, 0, -60); pose("chaise_plastique", -7.9, 3.0, 0, 120); pose("chaise_plastique", -0.2, 5.8, 0, 30)
	# cartons et caisses
	for i in 4:
		for j in 4 - i:
			for k in 2: pose("carton", -9.8 + j * 0.42 + i * 0.21, 7.4 + k * 0.54, i * 0.343, randf_range(-4, 4))
	for p in [[-13.4, -3.2, 0.9, 10], [-13.2, -3.9, 0.9, -14], [-13.3, -3.4, 1.255, 30]]: pose("caisse", p[0], p[1], p[2], p[3])
	for p in [[7.2, 1.4, 0, 0], [7.8, 1.5, 0, 4], [7.5, 1.45, 0.47, 12], [9.3, 1.2, 0, 84]]: pose("grande_caisse", p[0], p[1], p[2], p[3])
	for p in [[11.6, 7.2], [12.25, 7.35], [11.9, 7.9], [13.6, 6.3], [-14.6, 3.2]]: pose("baril", p[0], p[1], 0, randf() * 360)
	pose("baril", 12.0, 7.5, 0.884, 30); pose("baril", 9.6, 7.0, 0, 25, false, Vector3(90, 0, 0))
	# etageres chargees
	for i in 3:
		pose("etagere", -11.6 + i * 1.18, -10.55 + 0.0)
	pose("etagere", 14.2, 9.6, 0, 90); pose("etagere", 14.2, 8.4, 0, 90)
	pose("vase", -9.2, 4.6, 0); pose("vase", 8.6, -7.0, 3.2); pose("chaise", 7.6, -8.2, 3.2, 40); pose("carton", 11.0, -5.2, 3.2, 12); pose("carton", 11.5, -5.3, 3.2, -8)
	pose("canape", 13.2, -9.9, 3.2)
	pose("echelle", 6.0, 8.6, 0, 20); pose("diable", -7.2, 8.0, 0, 150); pose("caisse_outils", 3.4, -9.9, 0, 0)
	for p in [[2.2, 8.2, 0], [2.2, 8.2, 0.17], [2.25, 8.15, 0.34], [3.1, 8.6, 0]]: pose("pneu", p[0], p[1], p[2], randf() * 360, false, Vector3(90, 0, 0))
	pose("poubelle", -10.9, 10.3, 0, 40); pose("sac_poubelle", -11.6, 10.2); pose("barriere_beton", 12.8, 2.6, 0, 80)
	for i in 3: pose("vitre", 4.6 + 0.78 + i * 1.56, 4.6, 0.06, 0, true)
	for m in objets.get_children():
		if m.type == "vitre": m.position.y = 1.19

func surface(im: Node, n: String) -> MeshInstance3D:
	for m: MeshInstance3D in im.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with(n): return m
	push_error("module absent : " + n)
	return null

func immeuble() -> void:
	depart = Vector3(1.5, 33.03, 1.0); cap_depart = 0.0
	lumiere(Vector3(-46, 32, 0), 3.6, Color(1.0, 0.94, 0.86))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75; env.ambient_light_sky_contribution = 1.0
	env.tonemap_exposure = 0.95
	env.fog_enabled = true; env.fog_light_color = Color(0.68, 0.76, 0.86); env.fog_density = 0.0022; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.5
	decor("rue")
	var im: Node = load("res://assets/lieux/immeuble.glb").instantiate()
	var kit := {"rdc": surface(im, "rdc").mesh, "etage": surface(im, "etage").mesh, "corniche": surface(im, "corniche").mesh}
	im.free()
	tour(kit, Transform3D(), 9, Color.WHITE, true)
	var pres: bool = Reglages.qualite >= 1
	for v in [[-27.0, 31.0, PI, 7, Color(0.8, 0.85, 0.9)], [0.0, 31.0, PI, 6, Color(1.05, 1.0, 0.85)], [27.0, 31.0, PI, 8, Color(0.75, 0.7, 0.68)],
		[-29.5, 0.0, 0.0, 6, Color(0.95, 0.95, 0.9)], [29.5, 0.0, 0.0, 7, Color(0.7, 0.78, 0.8)], [0.0, -30.0, 0.0, 7, Color(0.9, 0.8, 0.75)]]:
		tour(kit, Transform3D(Basis(Vector3.UP, v[2]), Vector3(v[0], 0, v[1])), v[3], v[4], false, pres)
	var alea := RandomNumberGenerator.new(); alea.seed = 7
	for i in range(-5, 6):
		for j in range(-5, 6):
			if absi(i) <= 1 and j >= -1 and j <= 1: continue
			var p := Vector3(i * 29.0, 0, j * 31.0)
			tour(kit, Transform3D(Basis(Vector3.UP, PI * (j & 1)), p), alea.randi_range(5, 12), Color.from_hsv(alea.randf_range(0.02, 0.13), alea.randf_range(0.0, 0.25), alea.randf_range(0.55, 1.0)), false, false)
	# balcons
	var bal: PackedScene = load("res://assets/lieux/balcon.glb")
	var cb := corps_fixe("metal")
	for e in range(1, 9):
		for x in [-7.5, 1.5, 7.5]:
			if x == 1.5 and e % 2 == 0: continue
			if x == 7.5 and e > 4: continue
			var y := 3.7 + 3.2 * (e - 1) + 0.03
			var b: Node3D = bal.instantiate()
			b.position = Vector3(x, y, 7.5)
			add_child(b)
			for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				for s in m.mesh.get_surface_count():
					m.set_surface_override_material(s, Matieres.de("fer" if m.mesh.surface_get_material(s).resource_name.begins_with("fer") else "beton_clair"))
			bloc(cb, Vector3(x, y - 0.1, 8.1), Vector3(2.8, 0.22, 1.2))
			bloc(cb, Vector3(x, y + 0.51, 8.67), Vector3(2.77, 1.02, 0.05))
			for s in [-1, 1]: bloc(cb, Vector3(x + s * 1.36, y + 0.51, 8.1), Vector3(0.05, 1.02, 1.18))
			if e % 3 == 1: pose("chaise_plastique", x - 0.7, 8.05, y, 25 * e)
	for p in [[4.4, 2], [-3.2, 4], [10.4, 6], [4.4, 5]]: pose("clim", p[0], 7.5 + 0.2, 3.7 + 3.2 * (p[1] - 1) + 0.2, 180, true)
	# rue
	for p in [[-8.0, 12.75, 90], [-1.2, 12.8, 91], [9.4, 12.7, 269], [-14.5, 18.4, 270], [3.0, 18.45, 90], [16.0, 18.4, 268]]: pose("voiture", p[0], p[1], 0, p[2])
	for x in [-22.0, -11.5, 12.8, 24.0]: pose("lampadaire", x, 11.0, 0.15, 90, true)
	for x in [-16.0, 6.0, 20.0]: pose("lampadaire", x, 20.0, 0.15, 90, true)
	pose("borne", 6.6, 10.9, 0.15, 0, true)
	for p in [[-11.2, 8.4], [11.2, 8.3]]: pose("poubelle", p[0], p[1], 0.15, 60 * p[0]); pose("sac_poubelle", p[0] + 0.7, p[1] - 0.1, 0.15, 30 * p[1]); pose("carton", p[0] - 0.6, p[1] + 0.2, 0.15, 20)
	for i in 3: pose("barriere_beton", 13.5 + i * 1.7, 9.9, 0.15, 3 * i)
	pose("table", -2.6, 9.0, 0.15); pose("chaise", -3.2, 9.9, 0.15, 190); pose("chaise", -2.0, 9.9, 0.15, 170); pose("vase", -2.6, 9.0, 0.703)
	# sur le toit
	pose("chaise_plastique", 4.2, 2.4, 33.0, 160); pose("chaise_plastique", 5.4, 2.9, 33.0, 210); pose("caisse", 4.9, 1.7, 33.0, 12)
	pose("clim", -2.8, 5.0 * -1.0, 33.0); pose("echelle", 9.8, -1.0, 33.0, 75)
	for i in 3: pose("carton", -4.2 + 0.45 * i, -2.0, 33.0, 7 * i)

var mats_tour := {}
func tour(kit: Dictionary, t: Transform3D, etages: int, teinte: Color, detail: bool, vrai := true) -> void:
	var h := 3.7 + 3.2 * etages
	if not detail:
		var c := corps_fixe("beton"); c.transform = t
		bloc(c, Vector3(0, h * 0.5, 0), Vector3(24, h, 15))
	if not vrai:
		# loin : quatre murs avec la photo de la facade
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var q := func(a: Vector3, b: Vector3, ur: float, vr: float, n: Vector3) -> void:
			var pts := [a, b, b + Vector3.UP * h, a + Vector3.UP * h]
			var uv := [Vector2(0, vr), Vector2(ur, vr), Vector2(ur, 0), Vector2(0, 0)]
			for i in [0, 2, 1, 0, 3, 2]: st.set_normal(n); st.set_uv(uv[i]); st.add_vertex(pts[i])
		var v := h / 3.2
		q.call(Vector3(-12, 0, 7.5), Vector3(12, 0, 7.5), 1.0, v, Vector3.BACK); q.call(Vector3(12, 0, 7.5), Vector3(12, 0, -7.5), 0.625, v, Vector3.RIGHT)
		q.call(Vector3(12, 0, -7.5), Vector3(-12, 0, -7.5), 1.0, v, Vector3.FORWARD); q.call(Vector3(-12, 0, -7.5), Vector3(-12, 0, 7.5), 0.625, v, Vector3.LEFT)
		var m := MeshInstance3D.new(); m.mesh = st.commit(); m.transform = t
		var x := StandardMaterial3D.new()
		x.albedo_texture = load("res://assets/textures/facade.jpg"); x.albedo_color = teinte; x.roughness = 0.9
		m.material_override = x
		if t.origin.length() > 45.0: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var toit := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(24.5, 0.5, 15.5); toit.mesh = bm
		toit.transform = t * Transform3D(Basis(), Vector3(0, h + 0.1, 0)); toit.material_override = Matieres.de("beton_clair")
		toit.cast_shadow = m.cast_shadow
		add_child(toit)
		return
	for i in range(-1, etages + 1):
		var m := MeshInstance3D.new()
		m.mesh = kit["rdc"] if i < 0 else kit["corniche"] if i == etages else kit["etage"]
		m.transform = t * Transform3D(Basis(), Vector3(0, 0.0 if i < 0 else 3.7 + 3.2 * i, 0))
		if teinte != Color.WHITE:
			for s in m.mesh.get_surface_count():
				var o: StandardMaterial3D = m.mesh.surface_get_material(s)
				if o.resource_name.ends_with("plaster"):
					var cle := str(teinte)
					if not mats_tour.has(cle): mats_tour[cle] = o.duplicate(); mats_tour[cle].albedo_color = teinte
					m.set_surface_override_material(s, mats_tour[cle])
		add_child(m)
	if not detail:
		var toit := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(23.9, 0.3, 14.9); toit.mesh = bm
		toit.transform = t * Transform3D(Basis(), Vector3(0, h + 0.4, 0)); toit.material_override = Matieres.de("gravier"); add_child(toit)
