class_name Monde extends Node3D
## Construit une des deux maps.
var nom := ""
var depart := Vector3.ZERO
var cap_depart := 0.0
var soleil: DirectionalLight3D
var env: Environment
var sang: Sang
var objets: Node3D
var machines: Array[Machine] = []
var adversaire: Perso
var para: Parachute
var avion: Node3D
var t_saut := -1.0
var eau: Eau
var anime: Array[ShaderMaterial] = []    # matieres qui suivent le temps
var temps := 0.0
var ciel := "ciel"
var helices: Array[Node3D] = []
var circule: Array = []
var vitres: Material

func construit(n: String) -> void:
	nom = n
	sang = Sang.new(); add_child(sang)
	objets = Node3D.new(); add_child(objets)
	match n:
		"entrepot": entrepot()
		"immeuble": immeuble()
		"combat": combat()
		"crash": crash()
		"parachute": saut()
		"piscine": Lieux.piscine(self)
		"usine": Lieux.usine(self)
		"falaise": Lieux.falaise(self)
		"nuit": Lieux.nuit(self)
	qualite()
	Reglages.change.connect(qualite)
	Sons.ambiance_de({"entrepot": "entrepot", "parachute": "avion", "piscine": "piscine", "falaise": "mer", "nuit": "pluie", "usine": "entrepot"}.get(n, "vent"))

func qualite() -> void:
	var q: int = Reglages.qualite
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	soleil.directional_shadow_max_distance = [28.0, 60.0, 90.0][q] * (1.0 if nom != "parachute" else 0.6)
	env.ssao_enabled = q >= 1
	env.ssil_enabled = q >= 2
	env.glow_enabled = q >= 1
	env.ssr_enabled = q >= 1 and nom in ["nuit", "usine", "piscine", "entrepot", "ring"]
	env.ssr_max_steps = 56 if q == 1 else 160; env.ssr_fade_in = 0.08; env.ssr_fade_out = 1.2; env.ssr_depth_tolerance = 0.35
	env.volumetric_fog_enabled = q >= 2 and nom in ["entrepot", "usine", "nuit"]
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
	p.panorama = load("res://assets/textures/%s.hdr" % ciel)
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
			if b.x < a.x: var e := a; a = b; b = e
			var d := b - a
			bloc(r, (a + b) * 0.5 - Vector3(-d.y, d.x, 0).normalized() * 0.1, Vector3(d.length(), 0.2, k.w), Vector3(0, 0, atan2(d.y, d.x)))
			# garde-corps de chaque cote : on ne passe plus au travers
			if n == "entrepot" or k.has("garde"):
				var g := corps_fixe(mat, 1)
				for c in [-1.0, 1.0]: bloc(g, (a + b) * 0.5 + Vector3(0.28 * signf(d.y), 0.6, c * (k.w * 0.5 + 0.03)), Vector3(d.length() - 0.7, 0.85, 0.05), Vector3(0, 0, atan2(d.y, d.x)))
			continue
		var cle := mat + ("_m" if k.has("marche") else "")
		if not corps.has(cle): corps[cle] = corps_fixe(mat, 32 if k.has("marche") else 1)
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

func machine(genre: String, nm: String, x: float, z: float, ry: float, r: float, y := 0.0) -> Machine:
	var m := Machine.new(); m.genre = genre; m.nom = nm; m.rayon = r; m.monde = self
	add_child(m); m.position = Vector3(x, y, z); m.rotation.y = deg_to_rad(ry)
	machines.append(m)
	return m

func ajoute_adversaire(mode: int, ou: Vector3, cap := PI) -> void:
	if adversaire: adversaire.queue_free(); adversaire = null
	if mode < 0: return
	var q := Perso.new()
	q.qui = "ouvrier" if randf() < 0.5 else "sportive"
	q.joueur = false; q.sang = sang
	add_child(q)
	q.revivre(ou, cap)
	var i := IA.new(); i.p = q; i.mode = mode; i.base = ou
	q.vivant_ia = i
	adversaire = q
	if mode == 2:
		var a := pose("pistolet", ou.x, ou.z, ou.y + 1.0); a.sleeping = false
		q.combat.prend_objet(a)

func combat() -> void:
	depart = Vector3(0, 1.03, -4.6); cap_depart = PI * 0.0
	lumiere(Vector3(-38, 118, 0), 3.2, Color(1.0, 0.9, 0.78))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8; env.ambient_light_sky_contribution = 1.0; env.tonemap_exposure = 1.05
	decor("combat")
	var im: Node = load("res://assets/lieux/immeuble.glb").instantiate()
	var kit := {"rdc": surface(im, "rdc").mesh, "etage": surface(im, "etage").mesh, "corniche": surface(im, "corniche").mesh}
	im.free()
	var pres: bool = Reglages.qualite >= 1
	for v in [[-19.6, -3.0, PI / 2, 4, Color(0.85, 0.82, 0.8)], [19.6, -3.0, -PI / 2, 5, Color(1, 1, 1)], [0.0, -29.0, 0.0, 5, Color(0.8, 0.86, 0.9)], [-19.6, 21.5, PI / 2, 5, Color(1.0, 0.95, 0.85)], [19.6, 21.5, -PI / 2, 4, Color(0.75, 0.72, 0.7)], [0.0, 41.0, PI, 6, Color(0.95, 0.85, 0.8)]]:
		tour(kit, Transform3D(Basis(Vector3.UP, v[2]), Vector3(v[0], 0, v[1])), v[3], v[4], false, pres)
	for x in [-4.0, 4.0]:
		for z in [-7.0, 1.0]:
			var l := SpotLight3D.new(); l.position = Vector3(x * 1.36, 5.2, -3.0 + (z + 3.0) * 1.36); add_child(l); l.look_at(Vector3(0, 1, -3))
			l.spot_range = 11; l.spot_angle = 48; l.light_energy = 5.0; l.light_color = Color(1, 0.95, 0.85); l.add_to_group("lampes")
	for q in [["chaise", -5.6, -0.6, 70], ["chaise", -6.0, -2.2, 100], ["chaise_plastique", 5.4, -1.2, -80], ["chaise_plastique", 5.8, -3.0, -110], ["tabouret", 4.3, 1.8, 0], ["table", -4.6, 7.5, 10], ["bouteille", -4.2, 7.4, 0], ["bouteille", -4.7, 7.6, 40], ["bouteille", -5.1, 7.35, 80],
			["batte", -3.6, 7.6, 0], ["pistolet", -4.9, 7.7, 0], ["baril", 8.6, 4.0, 0], ["baril", 8.9, 5.0, 40], ["tonneau", -8.6, 2.0, 0], ["sac_poubelle", 7.6, 9.0, 20], ["sac_poubelle", 7.0, 9.6, 100], ["poubelle", -7.9, 5.4, 30], ["caisse", 7.6, 0.4, 20], ["grande_caisse", 8.4, -4.5, 80], ["carton", 7.4, 6.4, 5], ["carton", 7.5, 6.5, 30], ["table_pique_nique", 3.4, 9.4, 80], ["masse", 5.0, 7.0, 0], ["extincteur", -9.4, -6.5, 90], ["nain", -9.6, 0.0, 90]]:
		var h := 0.0
		if q[0] in ["bouteille", "pistolet"] or q[0] == "batte": h = 0.56
		if q[0] == "carton" and q[3] == 30: h = 0.35
		var o := pose(q[0], q[1], q[2], h, q[3], false, Vector3(90, 0, 0) if q[0] in ["batte", "masse", "pistolet"] else Vector3.ZERO)
		if q[0] == "pistolet": o.rotation = Vector3(PI / 2, 0.6, 0); o.position.y = 0.575
		if q[0] == "batte": o.position.y = 0.6
		if q[0] == "masse": o.position.y = 0.1
	ajoute_adversaire(1, Vector3(0, 1.03, -1.2), PI)

func crash() -> void:
	depart = Vector3(-6, 0.03, 4); cap_depart = PI * 0.75
	lumiere(Vector3(-48, -35, 0), 3.8, Color(1.0, 0.95, 0.87))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.75; env.ambient_light_sky_contribution = 1.0; env.tonemap_exposure = 0.95
	env.fog_enabled = true; env.fog_light_color = Color(0.68, 0.76, 0.86); env.fog_density = 0.003; env.fog_sky_affect = 0.0
	decor("crash")
	var pre := MeshInstance3D.new(); var pm2 := PlaneMesh.new(); pm2.size = Vector2(3000, 3000); pre.mesh = pm2; pre.position.y = -0.12
	var mh: StandardMaterial3D = Matieres.de("herbe").duplicate(); mh.uv1_scale = Vector3(100, 100, 1); pre.material_override = mh; add_child(pre)
	var cb := corps_fixe("herbe"); bloc(cb, Vector3(0, -1.1, 0), Vector3(3000, 2, 3000))
	for i in 34:
		var ang := i * TAU / 34.0
		pose("barriere_beton", cos(ang) * 74.0, sin(ang) * 58.0, 0, -rad_to_deg(ang) + 90, true)
	var c := pose("canon", -8, 0, 0, 90, true); c.position.y = Objet.info("canon").taille[1] * 0.5
	machine("canon", "Canon", -8, 0, 90, 3.2)
	var cat := machine("catapulte", "Catapulte", -24, 14, 90, 3.4)
	var mc := Lieux.modele(cat, "catapulte", Transform3D(), "bois", 1, ["bras"])
	var b := Node3D.new(); cat.add_child(b); b.position = Vector3(0.05, 1.04, 0.78); cat.bras = b
	mc.find_child("bras*", true, false).reparent(b, false)
	var mar := machine("marteau", "", 24, 16, 90, 0.0)
	var piv := AnimatableBody3D.new(); piv.sync_to_physics = false; piv.collision_layer = 1; piv.collision_mask = 0; piv.set_meta("matiere", "metal")
	mar.add_child(piv); piv.position.y = 6.3; mar.bras = piv
	piv.add_child(cube(Vector3(0, -2.2, 0), Vector3(0.16, 4.4, 0.16), "acier"))
	var tete := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.75; cy.bottom_radius = 0.75; cy.height = 1.9; tete.mesh = cy; tete.material_override = Matieres.de("acier_jaune"); tete.rotation.x = PI / 2; tete.position.y = -4.7; piv.add_child(tete)
	var cs := CollisionShape3D.new(); var cs2 := CylinderShape3D.new(); cs2.radius = 0.75; cs2.height = 1.9; cs.shape = cs2; cs.rotation.x = PI / 2; cs.position.y = -4.7; piv.add_child(cs)
	for q in [[0, -24, 2.4], [9, -24, 1.7], [-9, -24, 1.7]]: machine("trampoline", "", q[0], q[1], 0, q[2], 0.82)
	machine("voiture", "Se faire percuter", 14, -8, 90, 2.4)
	var plot := cube(Vector3(14, 0.01, -8), Vector3(3, 0.02, 3), "peinture_jaune"); add_child(plot)
	# mur de cartons, tonneaux et vitres devant le mur d'essai
	for i in 7:
		for j in 4: pose("carton" if (i + j) % 3 else "caisse_plastique", 41.0 + randf_range(-0.05, 0.05), -2.4 + i * 0.62, j * 0.345, 90)
	for i in 5: pose("tonneau", 38.0 + (i % 2) * 0.8, 3.0 + i * 0.85)
	for i in 3: var v := pose("vitre", 34.0, -4.0 + i * 1.6, 0, 90, true); v.position.y = 1.12
	for q in [["canape", 6, 7, 200], ["fauteuil_roulant", -34, -12, 90], ["baril", 26, -6, 0], ["baril", 27, -6.5, 0], ["pneu", 20, 6, 0], ["ballon", -3, 7, 0], ["canard", -2, 8, 30], ["table_pique_nique", 10, 10, 0], ["buste", 10, 3, 0], ["bibliotheque", 44.3, 6.0, 90], ["horloge", 44.4, 4.4, 90], ["nain", 12, 3, 0], ["batte", 2, 6, 0], ["pistolet", 3, 6.4, 0]]:
		var o := pose(q[0], q[1], q[2], 0, q[3], false, Vector3(90, 0, 0) if q[0] == "batte" else Vector3.ZERO)
		if q[0] == "batte": o.position.y = 0.06
		if q[0] == "pistolet": o.position.y = 0.08
	pose("fauteuil_roulant", -30.5, -17.5, 8.0, -90)

func cube(c: Vector3, t: Vector3, m: String) -> MeshInstance3D:
	var x := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = t; x.mesh = b; x.position = c; x.material_override = Matieres.de(m)
	return x

func saut() -> void:
	var H := 1100.0
	depart = Vector3(0, H + 0.02, -5.5); cap_depart = 0.0
	lumiere(Vector3(-44, 40, 0), 3.6, Color(1.0, 0.95, 0.88))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.8; env.ambient_light_sky_contribution = 1.0; env.tonemap_exposure = 0.95
	env.fog_enabled = true; env.fog_light_color = Color(0.66, 0.76, 0.88); env.fog_density = 0.00022; env.fog_sky_affect = 0.15; env.fog_aerial_perspective = 0.6
	# terrain de 2,4 km
	var N := 193; var T := 7200.0; var pas := T / (N - 1)
	var br := FastNoiseLite.new(); br.seed = 11; br.frequency = 0.0016; br.fractal_octaves = 4
	var haut := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length()
		return (br.get_noise_2d(x, z) * 95.0 + absf(br.get_noise_2d(x * 0.5 + 900, z * 0.5)) * 120.0) * smoothstep(110.0, 620.0, d) * (1.0 + smoothstep(1200.0, 3400.0, d) * 1.6)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := PackedFloat32Array()
	for j in N:
		for i in N:
			var x := -T / 2 + i * pas; var z := -T / 2 + j * pas; var y: float = haut.call(x, z)
			hs.append(y / pas)
			st.set_uv(Vector2(x, z)); st.set_normal(Vector3(haut.call(x - 6, z) - haut.call(x + 6, z), 12.0, haut.call(x, z - 6) - haut.call(x, z + 6)).normalized()); st.add_vertex(Vector3(x, y, z))
	for j in N - 1:
		for i in N - 1:
			var a := j * N + i
			for q in [a, a + 1, a + N, a + 1, a + N + 1, a + N]: st.add_index(q)
	st.generate_tangents()
	var sol := MeshInstance3D.new(); sol.mesh = st.commit(); add_child(sol)
	var mt := ShaderMaterial.new(); mt.shader = load("res://scripts/campagne.gdshader"); mt.set_shader_parameter("pre", Matieres.tex("leafy_grass", "diff")); mt.set_shader_parameter("relief", Matieres.tex("leafy_grass", "nor")); mt.set_shader_parameter("roche", Matieres.tex("aerial_grass_rock", "diff"))
	var bn := Eau.bruit_normal(0.01, 0.0); bn.normalize = true; mt.set_shader_parameter("bruit", bn)
	var im := Image.create(400, 400, false, Image.FORMAT_R8)
	for j in 400:
		for i in 400: im.set_pixel(i, j, Color(smoothstep(0.13, 0.24, br.get_noise_2d((i * 18.0 - 3600.0) * 3.0, (j * 18.0 - 3600.0) * 3.0)), 0, 0))
	mt.set_shader_parameter("foret", ImageTexture.create_from_image(im)); sol.material_override = mt
	var cs := corps_fixe("herbe"); var c := CollisionShape3D.new(); var hm := HeightMapShape3D.new(); hm.map_width = N; hm.map_depth = N; hm.map_data = hs; c.shape = hm; c.scale = Vector3.ONE * pas; cs.add_child(c)
	var loin := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(60000, 60000); loin.mesh = pl; loin.position.y = -6.0
	loin.material_override = mt; loin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(loin)
	# foret
	Lieux.arbres(self, func(al: RandomNumberGenerator) -> Vector3:
		for k in 60:
			var x := al.randf_range(-1300, 1300); var z := al.randf_range(-1300, 1300)
			if Vector2(x, z).length() > 85 and br.get_noise_2d(x * 3.0, z * 3.0) > 0.17 + al.randf() * 0.08: return Vector3(x, haut.call(x, z) - 0.5, z)
		return Vector3(0, -80, 0), [1200, 4200, 8000][Reglages.qualite], 5)
	# cible
	for r in [[12.0, Color(0.9, 0.9, 0.88)], [9.0, Color(0.75, 0.15, 0.08)], [6.0, Color(0.9, 0.9, 0.88)], [3.0, Color(0.75, 0.15, 0.08)]]:
		var d := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = r[0]; y.bottom_radius = r[0]; y.height = 0.02; y.radial_segments = 48; d.mesh = y; d.position.y = 0.02 + (12.0 - r[0]) * 0.004
		var m := StandardMaterial3D.new(); m.albedo_color = r[1]; m.roughness = 0.95; d.material_override = m; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(d)
	for q in [["table_pique_nique", 16, 4, 20], ["chaise_plastique", 18, 6, 200], ["chaise_plastique", 15, 7, 150], ["voiture", 24, -3, 60], ["tonneau", 13, 9, 0], ["canape", -15, 6, 120]]: pose(q[0], q[1], q[2], 0.02, q[3])
	# avion
	var la := OmniLight3D.new(); la.light_energy = 1.6; la.omni_range = 7.0; la.light_color = Color(1.0, 0.9, 0.75); la.position = Vector3(0, H + 2.3, -4.5); add_child(la)
	var lb: OmniLight3D = la.duplicate(); lb.position.z = 0.5; add_child(lb)
	avion = Node3D.new(); add_child(avion); avion.position.y = H
	var av := get_child_count()
	decor("soute")
	for x in get_children().slice(av): x.reparent(avion, false); (x as Node3D).position.z -= 3.2
	var an := Lieux.modele(avion, "antonov", Transform3D())
	for i in 4:
		var h := an.find_child("helice_%d" % i, true, false) as Node3D
		if h: helices.append(h)
	for q in [["caisse_mil", -0.55, -8.6, 90], ["caisse_mil", -0.55, -10.4, 90], ["grande_caisse", 0.5, -10.6, 4]]: pose(q[0], q[1], q[2], H + 0.02, q[3], true).reparent(avion, false)

func _process(dt: float) -> void:
	for i in helices.size(): helices[i].rotate_z(dt * (31.0 + i))
	temps += dt
	for q in circule: Lieux.roule(self, q, dt)
	for m in anime: m.set_shader_parameter("temps", temps)

func _physics_process(dt: float) -> void:
	if nom != "parachute" or not avion: return
	var p: Perso = null
	for q in get_tree().get_nodes_in_group("persos"): if q.joueur: p = q
	if not p: return
	p.vent = Vector3(1.5, 0, 0.8)
	if t_saut < 0.0:
		if p.etat == Perso.E.CHUTE and p.centre().y < avion.position.y - 1.6:
			t_saut = 0.0
			para = Parachute.new(); para.p = p; para.lacet = p.cap
			p.pilote = para
			p.etat_change.emit()
			Sons.ambiance_de("air")
	else:
		t_saut += dt
		avion.position += Vector3(0, minf(t_saut, 6.0) * 0.6, -minf(t_saut * 14.0, 60.0)) * dt

func reprend_saut() -> void:
	if para: para.nettoie(); para = null
	if avion: avion.position = Vector3(0, 1100, 0); avion.force_update_transform()
	t_saut = -1.0
	Sons.ambiance_de("avion")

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
		var haut := h + (0.55 if vrai else 0.35)
		bloc(c, Vector3(0, haut * 0.5, 0), Vector3(24.1, haut, 15.1))
		if vrai: bloc(c, Vector3(0, h + 0.35, 0), Vector3(24.5, 0.8, 15.5))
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
		if vitres:
			for s in m.mesh.get_surface_count():
				if String(m.mesh.surface_get_material(s).resource_name).ends_with("glass"): m.set_surface_override_material(s, vitres)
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
