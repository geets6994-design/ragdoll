class_name Perso extends CharacterBody3D
## Le personnage : marche en capture de mouvement, puis corps entierement physique.
signal blessure(texte: String)
signal mort_subite
signal etat_change

enum E { DEBOUT, TREBUCHE, CHUTE, RELEVE }
const S2 := ["_l", "_r"]
# masses (kg) d'un adulte de 77 kg ; rayon de la capsule ; [os suivant] ou boite
const SEG := {
	"pelvis": [11.0, "", "pelvis"], "spine_02": [11.0, "pelvis", ""], "spine_03": [15.5, "spine_02", ""], "head": [5.5, "spine_03", ""],
	"upperarm": [2.1, "spine_03", "lowerarm", 0.046], "lowerarm": [1.3, "upperarm", "hand", 0.038], "hand": [0.55, "lowerarm", ""],
	"thigh": [8.4, "pelvis", "calf", 0.076], "calf": [3.7, "thigh", "foot", 0.054], "foot": [1.2, "calf", ""]}
# limites en degres : flexion avant/arriere, ecart exterieur/interieur, torsion
const LIM := {"spine_02": [35, 18, 18, 18, 18], "spine_03": [30, 14, 16, 16, 22], "head": [48, 48, 32, 32, 58],
	"upperarm": [125, 48, 78, 48, 65], "lowerarm": [138, 2, 3, 3, 75], "hand": [62, 62, 22, 22, 8],
	"thigh": [112, 22, 42, 18, 32], "calf": [3, 138, 2, 2, 12], "foot": [24, 46, 16, 16, 12]}
const COUPLE := {"spine_02": 260.0, "spine_03": 220.0, "head": 55.0, "upperarm": 75.0, "lowerarm": 48.0, "hand": 9.0, "thigh": 330.0, "calf": 190.0, "foot": 60.0}
# vitesse de choc (m/s) qui casse
const CASSE := {"hand": 7.0, "lowerarm": 6.6, "upperarm": 8.0, "foot": 9.0, "calf": 8.6, "thigh": 10.5, "spine_02": 12.0, "spine_03": 11.5, "pelvis": 12.5, "head": 7.4}
const NOMS := {"hand": "Poignet", "lowerarm": "Avant-bras", "upperarm": "Bras", "foot": "Cheville", "calf": "Tibia", "thigh": "Fémur",
	"spine_02": "Colonne", "spine_03": "Côtes", "pelvis": "Bassin", "head": "Crâne"}

# inertie propre (kg.m2) : en travers du membre, dans l'axe
const INERT := {"thigh": [0.17, 0.06], "calf": [0.075, 0.022], "foot": [0.012, 0.008], "upperarm": [0.03, 0.011], "lowerarm": [0.018, 0.007], "hand": [0.004, 0.003]}

var etat := E.DEBOUT
var modele: Node3D
var sk: Skeleton3D
var anims := {}
var pistes := {}
var decal_course := 0.0
var os_id := {}
var suivis: Array[String] = []       # os animes, parents d'abord
var pose := {}                       # rotations locales voulues
var bassin := Vector3.ZERO
var phase := 0.0
var t_repos := 0.0
var vit := 0.0
var cap := 0.0
var rampe_anim := Vector2.ZERO
var membres := {}
var joints := {}
var infos_j := {}
var casses := {}
var mort := false
var degats := 0.0
var force_musc := {}
var t_etat := 0.0
var t_sol := -1.0
var t_air := 0.0
var choc_fort := false
var dir_chute := Vector3.FORWARD
var tr_vit := 1.0
var tr_duree := 1.0
var tr_pied := "_l"
var tr_h := 0.9
var rel_anim := ""
var rel_t := 0.0
var rel_de := {}
var rel_de_bassin := Vector3.ZERO
var sang: Sang
var entree := Vector2.ZERO
var courir := false
var immobile := 0.0
var os_monde := {}                   # pose precedente, pour les vitesses de depart
var vit_os := {}
var graine := 0.0
var dernier_pas := 0.0
var repos_rel := {}
var monde_y := 0.0
var h_chute := 0.0
var y_max := 0.0
var dbg := {}

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 16
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(52)
	var cs := CollisionShape3D.new()
	var cap3 := CapsuleShape3D.new()
	cap3.radius = 0.27; cap3.height = 1.78
	cs.shape = cap3; cs.position.y = 0.90; cs.name = "Capsule"
	add_child(cs)
	modele = load("res://assets/perso.glb").instantiate()
	add_child(modele)
	sk = modele.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ap.get_animation_list():
		var a := ap.get_animation(n)
		anims[String(n)] = a
		var d := {}
		for i in a.get_track_count():
			var o := String(a.track_get_path(i).get_concatenated_subnames())
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D: d[o] = i
			elif a.track_get_type(i) == Animation.TYPE_POSITION_3D and o == "pelvis": d["*"] = i
		pistes[String(n)] = d
	ap.queue_free()
	for i in sk.get_bone_count(): os_id[sk.get_bone_name(i)] = i
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head"] or n.rstrip("lr").trim_suffix("_") in ["clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball"]: suivis.append(n)
	habille()
	doigts()
	cale_phases()
	cree_corps()
	echantillonne(0.0)
	applique_pose()

func habille() -> void:
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		m.layers = 2
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.lod_bias = 2.0
		for s in m.mesh.get_surface_count():
			var x: StandardMaterial3D = m.mesh.surface_get_material(s).duplicate()
			x.metallic = 0.0
			x.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match String(m.name).get_slice(".", 0):
				"corps":
					x.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					x.roughness = 0.52; x.metallic_specular = 0.42
					x.subsurf_scatter_enabled = true; x.subsurf_scatter_strength = 0.16; x.subsurf_scatter_skin_mode = true
				"cheveux":
					x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; x.alpha_scissor_threshold = 0.42
					x.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					x.cull_mode = BaseMaterial3D.CULL_DISABLED; x.roughness = 0.6
				"cils", "sourcils":
					x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; x.roughness = 0.9
				"yeux":
					x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS; x.roughness = 0.06
				"habits":
					x.roughness = 0.93; x.metallic_specular = 0.25; x.albedo_color = Color(0.86, 0.87, 0.9)
					x.cull_mode = BaseMaterial3D.CULL_DISABLED
				"chaussures": x.roughness = 0.75
			m.set_surface_override_material(s, x)

func doigts() -> void:
	# mains detendues : doigts legerement plies
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		var b := n.get_slice("_", 0)
		if b in ["index", "middle", "ring", "pinky"]:
			var k := int(n.get_slice("_", 1))
			var g := sk.get_bone_global_rest(i).basis
			var main := sk.get_bone_global_rest(os_id["hand_" + n.right(1)])
			var l := (g.y).normalized()
			var s := 1.0 if n.ends_with("_l") else -1.0
			# axe de pliage : perpendiculaire au doigt et a la normale de la paume
			var travers := (sk.get_bone_global_rest(os_id["pinky_01_" + n.right(1)]).origin - sk.get_bone_global_rest(os_id["index_01_" + n.right(1)]).origin).normalized()
			var ang := [0.32, 0.42, 0.3][k - 1] as float
			var q := Quaternion((g.inverse() * travers).normalized(), ang * -s)
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * q)

# ------------------------------------------------------------------ animation
func lit(n: String, t: float) -> Dictionary:
	var a: Animation = anims[n]
	var d := {}
	t = fposmod(t, a.length) if n in ["repos", "marche", "course"] else clampf(t, 0, a.length)
	for o in suivis:
		if pistes[n].has(o): d[o] = a.rotation_track_interpolate(pistes[n][o], t)
		else: d[o] = sk.get_bone_rest(os_id[o]).basis.get_rotation_quaternion()
	d["*"] = a.position_track_interpolate(pistes[n]["*"], t)
	return d

func melange(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if k <= 0.0: return a
	if k >= 1.0: return b
	var d := {}
	for o in suivis: d[o] = (a[o] as Quaternion).slerp(b[o], k)
	d["*"] = (a["*"] as Vector3).lerp(b["*"], k)
	return d

func cale_phases() -> void:
	# aligne la course sur la marche : meme instant pour la cuisse gauche la plus en avant
	var f := func(n: String) -> float:
		var best := -9.0
		var bt := 0.0
		for i in 48:
			var t := i / 48.0
			var p := lit(n, t * anims[n].length)
			var g := sk.get_bone_global_rest(0).basis.get_rotation_quaternion()
			var q: Quaternion = g * p["pelvis"] * p["thigh_l"]
			var z := (q * Vector3.UP).z
			if z > best: best = z; bt = t
		return bt
	decal_course = f.call("course") - f.call("marche")

func echantillonne(dt: float) -> void:
	t_repos += dt
	var v := vit
	var foulee: float = lerpf(1.71 * anims["marche"].length, 4.28 * anims["course"].length, clampf((v - 1.71) / 2.57, 0, 1))
	foulee = maxf(foulee * clampf(v / 1.71, 0.55, 1.0), 0.6)
	var av := phase
	phase = fposmod(phase + v * dt / foulee, 1.0)
	var r := lit("repos", t_repos)
	if v > 0.05:
		var m := lit("marche", phase * anims["marche"].length)
		if v > 1.75: m = melange(m, lit("course", (phase + decal_course) * anims["course"].length), clampf((v - 1.75) / 2.2, 0, 1))
		pose = melange(r, m, clampf(v / 1.1, 0, 1))
		if (av < 0.12 and phase >= 0.12) or (av < 0.62 and phase >= 0.62):
			Sons.joue("pas", global_position, 0.12 + v * 0.06)
	else: pose = r
	bassin = pose["*"]

func applique_pose() -> void:
	for o in suivis: sk.set_bone_pose_rotation(os_id[o], pose[o])
	sk.set_bone_pose_position(os_id["pelvis"], bassin)

# ------------------------------------------------------------------ corps physique
func rg(o: String) -> Transform3D: return sk.get_bone_global_rest(os_id[o])

func cree_corps() -> void:
	var racine := Node3D.new()
	racine.name = "Corps"
	racine.top_level = true
	add_child(racine)
	for b in SEG:
		var paire: bool = not b in ["pelvis", "spine_02", "spine_03", "head"]
		for s in (S2 if paire else [""]):
			var n: String = b + s
			var m := Membre.new()
			m.nom = n; m.os = os_id[n]; m.name = n
			m.mass = SEG[b][0]
			var g := rg(n)
			var c := CollisionShape3D.new()
			var centre := g.origin       # repere modele
			var base := Basis()
			match b:
				"pelvis":
					c.shape = boite(Vector3(0.31, 0.19, 0.2)); centre = (rg("thigh_l").origin + rg("thigh_r").origin) * 0.5 + Vector3(0, 0.045, -0.012)
				"spine_02":
					c.shape = boite(Vector3(0.27, 0.2, 0.19)); centre = Vector3(0, (rg("spine_02").origin.y + rg("spine_03").origin.y) * 0.5 - 0.02, rg("spine_02").origin.z + 0.02)
				"spine_03":
					c.shape = boite(Vector3(0.33, 0.27, 0.22)); centre = Vector3(0, rg("upperarm_l").origin.y - 0.085, rg("spine_03").origin.z + 0.015)
				"head":
					var q := CapsuleShape3D.new(); q.radius = 0.088; q.height = 0.245
					c.shape = q; centre = rg("head").origin + Vector3(0, 0.085, 0.025)
				"hand":
					var l := (rg("middle_01" + s).origin - g.origin).normalized()
					c.shape = boite(Vector3(0.075, 0.16, 0.032)); base = repere(l); centre = g.origin + l * 0.085
				"foot":
					var bout := rg("ball" + s).origin
					c.shape = boite(Vector3(0.09, 0.075, 0.27)); centre = Vector3((bout.x + g.origin.x) * 0.5, 0.041, lerpf(g.origin.z, bout.z, 0.55))
					base = Basis(Vector3.UP, atan2(bout.x - g.origin.x, bout.z - g.origin.z))
				_:
					var f := rg(SEG[b][2] + s).origin
					var l := f - g.origin
					var q := CapsuleShape3D.new(); q.radius = SEG[b][3]; q.height = l.length() + q.radius * (0.7 if b != "calf" else 0.4)
					c.shape = q; base = repere(l.normalized()); centre = (g.origin + f) * 0.5
			var t := Transform3D(g.basis.orthonormalized(), centre)
			m.vers_os = t.affine_inverse() * g
			c.transform = Transform3D(t.basis.inverse() * base, Vector3.ZERO)
			m.add_child(c)
			m.collision_layer = 8
			m.collision_mask = 1 | 2 | 8
			m.contact_monitor = true
			m.max_contacts_reported = 6
			m.continuous_cd = true
			m.can_sleep = false
			m.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
			m.angular_damp = 0.25
			m.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
			m.linear_damp = 0.05
			var pm := PhysicsMaterial.new()
			pm.friction = 0.75 if b != "foot" else 0.95
			pm.bounce = 0.03
			m.physics_material_override = pm
			m.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			m.set_meta("ip", INERT[b][0] if INERT.has(b) else 0.12 if b != "head" else 0.03)
			if INERT.has(b): m.inertia = Vector3(INERT[b][0], INERT[b][1], INERT[b][0])
			racine.add_child(m)
			m.transform = t
			m.choc.connect(sur_choc)
			membres[n] = m
	# articulations, posees dans la pose de reference
	for n in membres:
		var b: String = n.trim_suffix("_l").trim_suffix("_r") if n != "pelvis" else n
		var pa: String = SEG[b][1]
		if pa == "": continue
		if not pa in ["pelvis", "spine_02", "spine_03"]: pa += n.right(2)
		var m: Membre = membres[n]
		m.parent = membres[pa]
		var piv := rg(n).origin
		if b == "spine_02": piv = rg("spine_01").origin
		if b == "head": piv = rg("neck_01").origin
		var j := Generic6DOFJoint3D.new()
		var lat := Vector3.RIGHT
		var l := (m.position - piv).normalized()
		if b in ["pelvis", "spine_02", "spine_03", "head"]: l = Vector3.UP
		elif b == "foot": l = Vector3.DOWN
		elif b == "hand": l = (rg("middle_01" + n.right(2)).origin - rg(n).origin).normalized()
		else: l = (rg(SEG[b][2] + n.right(2)).origin - piv).normalized()
		var z := (lat - l * l.dot(lat)).normalized()
		var bas := Basis(l, z.cross(l), z)
		j.transform = Transform3D(bas, piv)
		racine.add_child(j)
		j.node_a = j.get_path_to(m.parent)
		j.node_b = j.get_path_to(m)
		j.exclude_nodes_from_collision = true
		joints[n] = j
		regle_limites(n, 0.0)
		var q0 := m.parent.basis.get_rotation_quaternion().inverse() * m.basis.get_rotation_quaternion()
		infos_j[n] = {"b": b, "piv": piv, "q0": q0, "I": 1.0, "bas": bas, "l_loc": m.basis.inverse() * l}
		repos_rel[n] = q0
	for n in joints:
		infos_j[n].I = inertie(n)
		infos_j[n].piv_loc = (membres[n] as Membre).transform.affine_inverse() * (infos_j[n].piv as Vector3)
		var ch := [membres[n]]
		if true:
			for k in membres:
				var x: Membre = membres[k].parent
				while x:
					if x.nom == n: ch.append(membres[k])
					x = x.parent
		infos_j[n].chaine = ch
		var so := []
		match infos_j[n].b:
			"spine_02": so = ["pelvis", "thigh_l", "thigh_r"]
			"spine_03": so = ["spine_02", "pelvis", "thigh_l", "thigh_r"]
			"thigh", "upperarm", "head": so = ["pelvis", "spine_02", "spine_03"]
			_: so = [membres[n].parent.nom]
		infos_j[n].socle = so.map(func(k): return membres[k])
		infos_j[n].It = INERT[infos_j[n].b][1] * 1.6 if INERT.has(infos_j[n].b) else infos_j[n].I * 0.3
	for a in membres.values():
		for b in membres.values():
			if a != b and a.position.distance_to(b.position) < 0.34: a.add_collision_exception_with(b)
	fige(true)

func repere(y: Vector3) -> Basis:
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Basis(x, y, x.cross(y))

func boite(t: Vector3) -> Shape3D:
	# boite aux aretes arrondies : roule de facon plus naturelle
	var s := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	var h := t * 0.5
	var r := minf(h.x, minf(h.y, h.z)) * 0.55
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				p.append(Vector3(x * h.x, y * (h.y - r), z * (h.z - r)))
				p.append(Vector3(x * (h.x - r), y * h.y, z * (h.z - r)))
				p.append(Vector3(x * (h.x - r), y * (h.y - r), z * h.z))
	s.points = p
	return s

func inertie(n: String) -> float:
	var piv: Vector3 = infos_j[n].piv
	var somme := [0.0, 0.0]
	for k in membres:
		var dedans := false
		var x: Membre = membres[k]
		while x:
			if x.nom == n: dedans = true
			x = x.parent
		somme[0 if dedans else 1] += membres[k].mass * (membres[k].position.distance_squared_to(piv) + 0.006)
	return somme[0] * somme[1] / (somme[0] + somme[1])

func regle_limites(n: String, plus: float) -> void:
	var b := n.trim_suffix("_l").trim_suffix("_r") if n != "head" else n
	var L: Array = LIM[b]
	var j: Generic6DOFJoint3D = joints[n]
	var s := 1.0 if n.ends_with("_l") else -1.0
	var tr := deg_to_rad(L[4] + plus)
	# flexion : autour de z (vers l'avant = angle negatif pour un membre qui pend, positif pour le tronc)
	var f0 := deg_to_rad(L[0] + plus); var f1 := deg_to_rad(L[1] + plus)
	var e0 := deg_to_rad(L[2] + plus * 0.5); var e1 := deg_to_rad(L[3] + plus * 0.5)
	var z := Vector2(-f0, f1)
	if b in ["spine_02", "spine_03", "head"]: z = Vector2(-f1, f0)
	var y := Vector2(-e0, e1) if s > 0 else Vector2(-e1, e0)
	limites(j, tr, y, z)

func limites(j: Generic6DOFJoint3D, tr: float, y: Vector2, z: Vector2) -> void:
	var P := Generic6DOFJoint3D
	# Godot compte les angles dans le sens inverse de la regle de la main droite
	for q in [["x", Vector2(-tr, tr)], ["y", Vector2(-y.y, -y.x)], ["z", Vector2(-z.y, -z.x)]]:
		j.call("set_flag_" + q[0], P.FLAG_ENABLE_LINEAR_LIMIT, true)
		j.call("set_flag_" + q[0], P.FLAG_ENABLE_ANGULAR_LIMIT, true)
		j.call("set_param_" + q[0], P.PARAM_ANGULAR_LOWER_LIMIT, q[1].x)
		j.call("set_param_" + q[0], P.PARAM_ANGULAR_UPPER_LIMIT, q[1].y)

func fige(oui: bool) -> void:
	for m: Membre in membres.values():
		m.actif = false
		m.freeze = oui
		m.collision_layer = 0 if oui else 8
		m.collision_mask = 0 if oui else 11
	$Corps.process_mode = PROCESS_MODE_DISABLED if oui else PROCESS_MODE_INHERIT

func lance_corps(v_plus := Vector3.ZERO) -> void:
	# le corps physique reprend la pose et l'elan exacts de l'animation
	applique_pose()
	sk.force_update_all_bone_transforms()
	fige(false)
	for m: Membre in membres.values():
		var t := (sk.global_transform * sk.get_bone_global_pose(m.os)).orthonormalized() * m.vers_os.affine_inverse()
		m.freeze = true
		m.global_transform = t
		PhysicsServer3D.body_set_state(m.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, t)
		m.freeze = false
		var v: Array = vit_os.get(m.nom, [Vector3.ZERO, Vector3.ZERO])
		m.linear_velocity = (v[0] as Vector3).limit_length(8.0) + v_plus
		m.angular_velocity = (v[1] as Vector3).limit_length(12.0)
		m.v_avant = m.linear_velocity; m.w_avant = m.angular_velocity
		m.ignore_pas = 3
		m.au_sol = 0.0 if m.nom.begins_with("foot") else 9.0
		m.actif = true
	for n in joints: force_musc[n] = 1.0
	$Capsule.disabled = true
	collision_layer = 0
	t_etat = 0.0; t_sol = -1.0; t_air = 0.0; choc_fort = false; immobile = 0.0
	y_max = global_position.y; h_chute = 0.0
	graine = randf() * 100.0

func suit_vitesses(dt: float) -> void:
	for m: Membre in membres.values():
		var t := sk.global_transform * sk.get_bone_global_pose(m.os) * m.vers_os.affine_inverse()
		if os_monde.has(m.nom):
			var a: Transform3D = os_monde[m.nom]
			var q := (t.basis.orthonormalized() * a.basis.orthonormalized().inverse()).get_rotation_quaternion()
			if q.w < 0: q = -q
			vit_os[m.nom] = [(t.origin - a.origin) / dt, (q.get_axis() * q.get_angle() / dt) if q.get_angle() > 1e-4 else Vector3.ZERO]
		os_monde[m.nom] = t

# ------------------------------------------------------------------ actions
func avant() -> Vector3: return Vector3(sin(cap), 0, cos(cap))

func tomber() -> void:
	if etat == E.CHUTE or etat == E.RELEVE and rel_t < 0.3: return
	if etat == E.TREBUCHE:
		etat = E.CHUTE; t_etat = 0.0; etat_change.emit(); return
	var v := velocity
	v.y = 0
	dir_chute = v.normalized() if v.length() > 0.8 else avant().rotated(Vector3.UP, [0.0, 0.5, -0.5, 1.4, -1.4, PI, 2.6].pick_random())
	lance_corps()
	# perte d'equilibre : le haut du corps part, les jambes lachent
	var k := 0.35 if Reglages.chute == 1 else 0.95
	for n in ["spine_03", "head", "spine_02", "upperarm_l", "upperarm_r"]: membres[n].linear_velocity += dir_chute * k * (1.0 if n != "spine_02" else 0.6)
	etat = E.CHUTE
	Sons.joue("frottement", global_position + Vector3.UP, 0.5)
	etat_change.emit()

func trebucher() -> void:
	if etat != E.DEBOUT: return
	var v := Vector3(velocity.x, 0, velocity.z)
	dir_chute = v.normalized() if v.length() > 0.5 else avant()
	tr_vit = clampf(v.length(), 1.5, 4.6)
	tr_pied = "_l" if phase < 0.5 else "_r"
	tr_duree = randf_range(0.95, 1.45) + (0.15 if v.length() > 3 else 0.0)
	lance_corps(dir_chute * maxf(0.0, 1.1 - v.length()))
	membres["foot" + tr_pied].linear_velocity *= 0.05
	membres["calf" + tr_pied].linear_velocity *= 0.4
	for q in S2: membres["foot" + q].physics_material_override.friction = 0.35
	tr_h = membres["pelvis"].global_position.y
	etat = E.TREBUCHE
	Sons.joue("pas", global_position, 0.8, 0.8)
	Sons.joue("voix", global_position + Vector3.UP * 1.6, 0.35)
	etat_change.emit()

func peut_se_relever() -> bool: return etat == E.CHUTE and not mort and t_etat > 0.4 and membres["pelvis"].linear_velocity.length() < 1.6

func se_relever() -> void:
	if not peut_se_relever(): return
	var pel: Membre = membres["pelvis"]
	var g := pel.global_transform * pel.vers_os
	var ro := rg("pelvis").basis.orthonormalized()
	var orient := g.basis.orthonormalized() * ro.inverse()   # repere du modele dans le monde
	var dos := orient.z.y > 0.0
	rel_anim = "relever_dos" if dos else "relever_ventre"
	# pose actuelle memorisee
	rel_de.clear()
	for o in suivis: rel_de[o] = sk.get_bone_pose_rotation(os_id[o])
	var a0 := lit(rel_anim, 0.0)
	var q0 := Basis(sk.get_bone_global_rest(0).basis.get_rotation_quaternion() * a0["pelvis"]) * ro.inverse()
	var tete_a := q0.y; var tete_m := orient.y
	cap = atan2(tete_m.x, tete_m.z) - atan2(tete_a.x, tete_a.z)
	var pp := g.origin
	var e := get_world_3d().direct_space_state
	var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 0.4, pp + Vector3.DOWN * 1.6, 3))
	var y := (r.position.y as float) if r else pp.y - 0.12
	var dec := sk.get_bone_global_rest(0) * (a0["*"] as Vector3)
	var loc := Basis(Vector3.UP, cap) * Vector3(dec.x, 0, dec.z)
	global_position = Vector3(pp.x, y, pp.z) - loc
	velocity = Vector3.ZERO
	modele.transform = Transform3D(Basis(Vector3.UP, cap), Vector3.ZERO)
	var inv := (sk.global_transform * sk.get_bone_global_rest(0)).affine_inverse()
	rel_de_bassin = inv * g.origin
	rel_de["pelvis"] = (inv.basis.orthonormalized() * g.basis.orthonormalized()).get_rotation_quaternion()
	fige(true)
	soigne()
	rel_t = 0.0
	etat = E.RELEVE
	Sons.joue("frottement", pp, 0.6)
	etat_change.emit()

func soigne() -> void:
	for n in casses: if joints.has(n): regle_limites(n, 0.0)
	casses.clear(); degats = 0.0; mort = false

func revivre(p: Vector3, c := 0.0) -> void:
	fige(true); soigne()
	global_position = p; velocity = Vector3.ZERO; cap = c; vit = 0.0
	modele.transform = Transform3D(Basis(Vector3.UP, c), Vector3.ZERO)
	$Capsule.disabled = false; collision_layer = 4
	os_monde.clear(); vit_os.clear()
	etat = E.DEBOUT; echantillonne(0.0); applique_pose(); etat_change.emit()

func centre() -> Vector3:
	if etat in [E.CHUTE, E.TREBUCHE]: return membres["pelvis"].global_position.lerp(membres["spine_03"].global_position, 0.5)
	if etat == E.RELEVE: return (sk.global_transform * sk.get_bone_global_pose(os_id["spine_02"])).origin
	return global_position + Vector3.UP * 1.2

func vitesse() -> Vector3:
	return membres["pelvis"].linear_velocity if etat in [E.CHUTE, E.TREBUCHE] else velocity

# ------------------------------------------------------------------ boucle
func _physics_process(dt: float) -> void:
	t_etat += dt
	match etat:
		E.DEBOUT: marche(dt)
		E.TREBUCHE: trebuche(dt)
		E.CHUTE: chute(dt)
		E.RELEVE: releve(dt)

func marche(dt: float) -> void:
	var d := Vector3(entree.x, 0, entree.y)
	var but := d.limit_length(1.0) * (4.6 if courir else 1.75)
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(but, dt * (7.0 if d.length() > 0.05 else 9.0))
	velocity = Vector3(h.x, velocity.y - 9.81 * dt, h.z)
	if h.length() > 0.15:
		cap = lerp_angle(cap, atan2(h.x, h.z), 1.0 - exp(-dt * 9.0))
	if is_on_floor(): t_air = 0.0
	else: t_air += dt
	var avant_v := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is Objet and (not o.freeze or o.seuil < 1e8):
			var n := -c.get_normal(); n.y = 0
			if o.seuil < 1e8: o.choque(maxf(0.0, avant_v.dot(n.normalized())) * 0.9, c.get_position())
			o.apply_impulse(n * minf(o.mass * 0.05, 1.1) * maxf(0.2, avant_v.length()), c.get_position() - o.global_position)
	if d.length() > 0.3 and is_on_wall() and obstacle(h.normalized() if h.length() > 0.3 else d.normalized(), Vector2(avant_v.x, avant_v.z).length()): return
	var reel := get_real_velocity(); reel.y = 0
	vit = lerpf(vit, reel.length(), 1.0 - exp(-dt * 14.0))
	if vit < 0.04: vit = 0.0
	modele.transform = Transform3D(Basis(Vector3.UP, cap), Vector3.ZERO)
	echantillonne(dt)
	applique_pose()
	suit_vitesses(dt)
	# le sol se derobe : le corps prend le relais tout seul
	if t_air > 0.16 and velocity.y < -1.2:
		var e := get_world_3d().direct_space_state
		if not e.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.1, global_position + Vector3.DOWN * 0.7, 19)):
			dir_chute = h.normalized() if h.length() > 0.2 else avant()
			lance_corps(); etat = E.CHUTE; etat_change.emit()

func obstacle(dir: Vector3, v: float) -> bool:
	# un rebord : on l'enjambe en marchant, on s'y prend les pieds en courant
	var e := get_world_3d().direct_space_state
	var a := global_position + dir * 0.42
	var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.0, a + Vector3.UP * 0.03, 3))
	if r.is_empty(): return false
	var haut: float = r.position.y - global_position.y
	if haut < 0.05 or haut > 0.9: return false
	if v > 3.0 and haut > 0.12:
		velocity = dir * v
		trebucher()
		return true
	if haut < 0.34 and r.normal.y > 0.8:
		global_position += Vector3.UP * (haut + 0.02) + dir * 0.09
	return false

func cible_rel(p: Dictionary, n: String) -> Quaternion:
	match infos_j[n].b:
		"spine_02": return p["spine_01"] * p["spine_02"]
		"head": return p["neck_01"] * p["head"]
		"upperarm": return p["clavicle" + n.right(2)] * p[n]
	return p[n]

func rel_modele(n: String, r: Quaternion) -> Quaternion:
	# r : rotation dans le repere du modele, depuis la pose de reference
	var m: Membre = membres[n]
	var bp := rg(m.parent.nom).basis.get_rotation_quaternion()
	return bp.inverse() * r * bp * (repos_rel[n] as Quaternion)

func muscle(n: String, but: Quaternion, w: float, k: float, dt: float) -> void:
	k *= force_musc[n]
	var c: Membre = membres[n]
	var p := c.parent
	var I: float = infos_j[n].I
	var wr := c.angular_velocity - p.angular_velocity
	var err := Vector3.ZERO
	if k > 0.002:
		var q := p.global_basis.get_rotation_quaternion() * but * c.global_basis.get_rotation_quaternion().inverse()
		if q.w < 0: q = -q
		var a := q.get_angle()
		if a > 1e-4: err = q.get_axis() * a
	# la torsion se calcule a part : un membre tourne tres facilement dans son axe
	var l: Vector3 = c.global_basis * (infos_j[n].l_loc as Vector3)
	var tronc: bool = not INERT.has(infos_j[n].b)
	var et := err.dot(l); var wt := wr.dot(l)
	if tronc: et = 0.0; wt = 0.0
	err -= l * et; wr -= l * wt
	var kp := w * w * k
	var kd := 2.0 * w * k + 1.1     # la fin : frottement passif de l'articulation
	var den := 1.0 + kd * dt + kp * dt * dt
	var t := (err * kp - wr * (kd + kp * dt)) * I / den
	t = t.limit_length(COUPLE[infos_j[n].b] * maxf(k, 0.12))
	var tt := l * ((et * kp - wt * (kd + 2.0 + kp * dt)) * (infos_j[n].It as float) / (den + 2.0 * dt))
	c.apply_torque(tt)
	p.apply_torque(-tt)
	moment(n, t)

func moment(n: String, t: Vector3) -> void:
	# le muscle fait tourner toute la chaine (cuisse + mollet + pied) comme un bloc :
	# chaque segment recoit sa part exacte, sans attendre que les articulations la transmettent
	var c: Membre = membres[n]
	var p := c.parent
	var T := t.length()
	if T < 1e-5: return
	var u := t / T
	var piv: Vector3 = c.global_transform * (infos_j[n].piv_loc as Vector3)
	var I := 0.0
	for d: Membre in infos_j[n].chaine: I += d.mass * u.cross(d.global_position - piv).length_squared() + float(d.get_meta("ip"))
	var a := t / I
	var somme := Vector3.ZERO
	for d: Membre in infos_j[n].chaine:
		var f := a.cross(d.global_position - piv) * d.mass
		d.apply_central_force(f)
		d.apply_torque(a * float(d.get_meta("ip")))
		somme += f
	reaction(infos_j[n].socle, piv, -somme, -t)

func reaction(socle: Array, piv: Vector3, F: Vector3, t: Vector3) -> void:
	# l'autre cote (le tronc pour un bras ou une jambe) encaisse la reaction, en bloc lui aussi
	var M := 0.0
	var com := Vector3.ZERO
	for d: Membre in socle: M += d.mass; com += d.global_position * d.mass
	com /= M
	var tq := t + (piv - com).cross(F)
	var u := tq.normalized()
	var I := 0.0
	for d: Membre in socle: I += d.mass * u.cross(d.global_position - com).length_squared() + float(d.get_meta("ip"))
	var a := tq / I
	for d: Membre in socle:
		d.apply_central_force((F / M + a.cross(d.global_position - com)) * d.mass)
		d.apply_torque(a * float(d.get_meta("ip")))

func pointe(n: String, dir: Vector3, w: float, k: float, dt: float) -> void:
	# oriente un membre vers une direction du monde (reflexe des bras)
	k *= force_musc[n]
	if k < 0.01: return
	var c: Membre = membres[n]
	var l: Vector3 = c.global_basis * (infos_j[n].l_loc as Vector3)
	var ax := l.cross(dir)
	var s := ax.length()
	if s < 1e-3: return
	var err := ax / s * atan2(s, l.dot(dir))
	var I: float = infos_j[n].I
	var wr := c.angular_velocity - c.parent.angular_velocity
	wr -= l * wr.dot(l)
	var kp := I * w * w * k
	var kd := 2.0 * I * w * k
	var t := (err * kp - wr * (kd + kp * dt)) / (1.0 + (kd * dt + kp * dt * dt) / I)
	t = t.limit_length(COUPLE[infos_j[n].b] * k)
	moment(n, t)

func touche_sol() -> bool:
	for n in ["pelvis", "spine_02", "spine_03", "head", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r"]:
		if membres[n].au_sol < 0.03: return true
	return false

func trebuche(dt: float) -> void:
	var pel: Membre = membres["pelvis"]
	var x := t_etat / tr_duree
	var ch: Membre = membres["spine_03"]
	# les jambes courent apres le corps, le buste part en avant, l'aide faiblit
	var vh := Vector3(pel.linear_velocity.x, 0, pel.linear_velocity.z)
	phase = fposmod(phase + clampf(1.1 + vh.length() * 0.2, 1.25, 2.1) * dt, 1.0)
	var c := melange(lit("marche", phase * anims["marche"].length), lit("course", (phase + decal_course) * anims["course"].length), clampf(0.55 + vh.length() * 0.15, 0, 1))
	var droit := Quaternion(Vector3.UP, atan2(dir_chute.x, dir_chute.z)) * sk.get_bone_global_rest(0).basis.get_rotation_quaternion()
	var aide := clampf(1.55 - x * 1.2, 0, 1)
	for n in joints:
		var b: String = infos_j[n].b
		if b in ["thigh", "calf", "foot"]:
			var accroche: bool = n.ends_with(tr_pied) and t_etat < 0.22
			var but_j := cible_rel(c, n)
			if b == "thigh":
				# le pas vise le monde, pas le bassin qui bascule : le pied passe devant
				var lateral := Vector3.UP.cross(dir_chute)
				var gm: Quaternion = Quaternion(lateral, -0.42) * droit * c["pelvis"] * c[n]
				var lj: Vector3 = gm * (infos_j[n].l_loc as Vector3); dbg[n.right(2)] = rad_to_deg(atan2(lj.dot(dir_chute), -lj.y))
				but_j = pel.global_basis.get_rotation_quaternion().inverse() * gm
			muscle(n, but_j, 19.0 if b == "thigh" else 17.0, 0.15 if accroche else lerpf(1.25, 0.6, clampf(x, 0, 1)), dt)
		elif b in ["upperarm", "lowerarm", "hand"]:
			if b == "upperarm":
				var s := 1.0 if n.ends_with("_l") else -1.0
				var a := t_etat * 11.0 + s * 1.2 + graine
				var lat := (ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()) * Vector3(s, 0, 0)
				var but := (lat * 0.9 + dir_chute * (0.55 + 0.6 * sin(a)) + Vector3.UP * (0.15 + 0.55 * cos(a)) + Vector3.DOWN * x * 0.5).normalized()
				pointe(n, but, 11.0, 0.8, dt)
				muscle(n, repos_rel[n], 5.0, 0.05, dt)
			elif b == "lowerarm": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.7)), 11.0, 0.6, dt)
			else: muscle(n, repos_rel[n], 9.0, 0.5, dt)
		elif b == "head": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.25 * x)), 12.0, 0.8, dt)
		else: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.18 + 0.12 * sin(t_etat * 9.0))), 14.0, 0.9, dt)
	# equilibre qui se perd : hauteur du bassin et inclinaison du buste
	var mt := 77.0
	var but_h := tr_h - 0.05 - 0.2 * smoothstep(0.15, 1.1, x)
	var pied_y := minf(membres["foot_l"].global_position.y, membres["foot_r"].global_position.y)
	var appui: bool = membres["foot_l"].au_sol < 0.12 or membres["foot_r"].au_sol < 0.12
	if not appui: aide *= 0.35
	if pel.global_position.y - pied_y < 1.15:
		var f := (but_h - pel.global_position.y) * 130.0 - pel.linear_velocity.y * 20.0 + 9.81
		pel.apply_central_force(Vector3.UP * mt * clampf(f, 0.0, 17.0) * aide)
	var vb := tr_vit * (1.0 if x < 0.7 else 0.85)
	pel.apply_central_force((dir_chute * vb - vh) * mt * 3.2 * aide)
	var incl := deg_to_rad(lerpf(14, 66, smoothstep(0.0, 1.0, x)))
	var haut := (Vector3.UP * cos(incl) + dir_chute * sin(incl)).normalized()
	var tot := ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()
	var tz := tot * Vector3.UP
	var tq := tz.cross(haut) * 420.0 * aide - ch.angular_velocity * 26.0 * aide
	# garde le buste face a la chute
	tq += tot.z.cross(dir_chute) * Vector3(0, 1, 0) * 90.0 * aide
	ch.apply_torque(tq.limit_length(330.0))
	var top := pel.global_basis * rg("pelvis").basis.orthonormalized().inverse()
	var hb := (Vector3.UP * cos(incl * 0.45) + dir_chute * sin(incl * 0.45)).normalized()
	pel.apply_torque((top.y.cross(hb) * 460.0 * aide - pel.angular_velocity * 24.0 * aide + top.z.cross(dir_chute) * Vector3(0, 1, 0) * 90.0 * aide).limit_length(340.0))
	if x > 1.0 or t_etat > 0.25 and touche_sol() or pel.global_position.y < tr_h - 0.45:
		etat = E.CHUTE; t_etat = 0.0
		etat_change.emit()

func chute(dt: float) -> void:
	if t_etat <= dt * 1.5: for q in S2: membres["foot" + q].physics_material_override.friction = 0.95
	var pel: Membre = membres["pelvis"]
	var ch: Membre = membres["spine_03"]
	var mode: int = Reglages.chute
	var sol := touche_sol()
	var pieds: bool = membres["foot_l"].au_sol < 0.1 or membres["foot_r"].au_sol < 0.1
	if sol or pieds: t_air = 0.0
	else: t_air += dt
	if sol and t_sol < 0: t_sol = 0.0
	if t_sol >= 0: t_sol += dt
	y_max = maxf(y_max, pel.global_position.y)
	var v := pel.linear_velocity
	# resistance de l'air sur les grandes chutes (vitesse limite ~ 53 m/s)
	if v.length() > 6.0:
		for m: Membre in membres.values(): m.apply_central_force(-m.linear_velocity * m.linear_velocity.length() * 0.0035 * m.mass)
	var k := 0.0       # tonus general
	match mode:
		0: k = 0.85 if t_sol < 0 else 0.85 * exp(-maxf(t_sol - 0.12, 0.0) * (9.0 if choc_fort else 4.0))
		1: k = 0.0
		2: k = 0.95 if t_sol < 0 else maxf(0.22, 0.95 - t_sol * 0.3)
	if mort: k = 0.0
	var plane := t_air > 0.45 and v.y < -3.0
	for n in joints:
		var b: String = infos_j[n].b
		var s := 1.0 if n.ends_with("_l") else -1.0
		if k < 0.015:
			muscle(n, repos_rel[n], 4.0, 0.012, dt)
			continue
		var a := t_etat * 7.5 + graine + s * 1.4
		match b:
			"thigh":
				if plane: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.7 + 0.75 * sin(a * 0.8))), 9.0, k * 0.7, dt)
				elif t_sol < 0: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.55)), 8.0, k * 0.3, dt)
				else: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.75 if mode == 2 else -0.3)), 7.0, k * 0.5, dt)
			"calf":
				if plane: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.85 + 0.6 * cos(a * 0.8))), 9.0, k * 0.7, dt)
				elif t_sol < 0: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 1.0)), 8.0, k * 0.28, dt)
				else: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 1.1 if mode == 2 else 0.5)), 7.0, k * 0.45, dt)
			"foot": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.3)), 9.0, k * 0.4, dt)
			"upperarm":
				var tot := ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()
				var lat := tot * Vector3(s, 0, 0)
				var but: Vector3
				if plane and v.y > -40.0 and not proche_sol(3.0):
					but = (lat * 0.8 + Vector3(sin(a) * 0.9, 0.35 + cos(a) * 0.9, cos(a * 0.7) * 0.5)).normalized()
				elif mode == 2 and t_sol >= 0:
					but = (tot * Vector3(s * 0.25, 0.55, 0.8)).normalized()      # protege la tete
				else:
					# les mains cherchent le sol, la ou le corps va tomber
					var sens := Vector3(ch.linear_velocity.x, 0, ch.linear_velocity.z)
					sens = sens.normalized() if sens.length() > 0.4 else dir_chute
					but = (Vector3.DOWN * 0.75 + sens * 0.85 + lat * 0.35).normalized()
				pointe(n, but, 13.0, k, dt)
				muscle(n, repos_rel[n], 5.0, 0.04, dt)
			"lowerarm": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -1.7 if mode == 2 and t_sol >= 0 else -0.45)), 13.0, k * 0.85, dt)
			"hand": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.5)), 10.0, k * 0.5, dt)
			"head":
				# la tete se detourne du sol
				var tot2 := ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()
				var f := 0.55 if tot2.z.y > -0.1 else -0.45
				muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, f)), 13.0, k, dt)
			_: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.28 if mode == 2 else 0.1)), 11.0, k * 0.7, dt)
	# respiration au sol, tant qu'il vit
	if not mort and t_sol > 0.6:
		var r := sin(t_etat * 2.6) * 7.0
		var ax := (ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()).x
		ch.apply_torque(ax * r); membres["spine_02"].apply_torque(-ax * r)
	immobile = immobile + dt if v.length() < 0.15 else 0.0
	if mort and immobile > 0.5 and immobile < 1.0:
		var tete: Membre = membres["head"]
		var e := get_world_3d().direct_space_state
		var q := e.intersect_ray(PhysicsRayQueryParameters3D.create(tete.global_position, tete.global_position + Vector3.DOWN * 0.6, 1))
		if q: sang.demarre_flaque(q.position, q.normal)

func proche_sol(d: float) -> bool:
	var p: Vector3 = membres["pelvis"].global_position
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * d, 1)).is_empty()

func releve(dt: float) -> void:
	rel_t += dt * 1.25
	var a := lit(rel_anim, maxf(0.0, rel_t - 0.45))
	var k := smoothstep(0.0, 0.75, rel_t)
	var L: float = anims[rel_anim].length + 0.45
	pose = melange(rel_de.merged({"*": rel_de_bassin}), a, k)
	if rel_t > L - 0.6: pose = melange(pose, lit("repos", t_repos), smoothstep(L - 0.6, L, rel_t))
	bassin = pose["*"]
	applique_pose()
	if rel_t >= L:
		$Capsule.disabled = false; collision_layer = 4
		etat = E.DEBOUT; vit = 0.0; t_air = 0.0; os_monde.clear(); vit_os.clear()
		etat_change.emit()

func _process(_dt: float) -> void:
	if etat in [E.CHUTE, E.TREBUCHE]:
		var pel: Membre = membres["pelvis"]
		modele.global_transform = Transform3D(Basis(Vector3.UP, cap), pel.global_position - Vector3.UP * 0.95)
		suis_corps()

func suis_corps() -> void:
	# le squelette visible epouse les segments physiques
	var inv := sk.global_transform.affine_inverse()
	var g := {}
	for n in membres:
		var m: Membre = membres[n]
		g[n] = inv.basis.orthonormalized() * (m.global_transform * m.vers_os).basis.orthonormalized()
	var pel: Membre = membres["pelvis"]
	var rac := sk.get_bone_global_rest(0)
	sk.set_bone_pose_position(os_id["pelvis"], rac.affine_inverse() * (inv * (pel.global_transform * pel.vers_os).origin))
	var glob := {"Root": rac.basis.get_rotation_quaternion()}
	for o in suivis:
		var pa := sk.get_bone_name(sk.get_bone_parent(os_id[o]))
		var q: Quaternion
		if g.has(o): q = (g[o] as Basis).get_rotation_quaternion()
		else:
			var r := sk.get_bone_rest(os_id[o]).basis.get_rotation_quaternion()
			q = glob[pa] * r
			if o == "spine_01": q = entre("pelvis", "spine_02", o, g, 0.5)
			elif o == "neck_01": q = entre("spine_03", "head", o, g, 0.45)
		glob[o] = q
		sk.set_bone_pose_rotation(os_id[o], (glob[pa] as Quaternion).inverse() * q)

func entre(a: String, b: String, o: String, g: Dictionary, k: float) -> Quaternion:
	var qa := (g[a] as Basis).get_rotation_quaternion() * rg(a).basis.get_rotation_quaternion().inverse()
	var qb := (g[b] as Basis).get_rotation_quaternion() * rg(b).basis.get_rotation_quaternion().inverse()
	return qa.slerp(qb, k) * rg(o).basis.get_rotation_quaternion()

# ------------------------------------------------------------------ chocs
func sur_choc(m: Membre, v: float, p: Vector3, n: Vector3, o: Object) -> void:
	var b: String = m.nom.trim_suffix("_l").trim_suffix("_r") if not m.nom in ["pelvis", "head"] else m.nom
	var mou := 1.0
	var mat := "beton"
	if o is Objet:
		mat = o.matiere
		if mat in ["tissu", "caoutchouc", "carton"]: mou = 0.4
		o.choque.call_deferred(v * (o.mass + 14.0) / o.mass * clampf(m.mass / 6.0, 0.35, 1.3), p)
	elif o is Node and o.has_meta("matiere"):
		mat = o.get_meta("matiere")
		if mat == "tissu": mou = 0.35
	var gros: bool = b in ["pelvis", "spine_02", "spine_03", "thigh", "head"]
	if v > 1.6:
		var f := clampf((v - 1.0) / 8.0, 0.06, 1.0)
		if mou < 1.0: Sons.joue("tissu", p, f)
		elif gros: Sons.joue("corps", p, f)
		else: Sons.joue("chair" if v > 3.0 else "pas", p, f * 0.7)
		if mat == "metal" and v > 2.5: Sons.joue("metal", p, f * 0.7, 0.8)
		elif mat == "voiture" and v > 2.5: Sons.joue("voiture", p, f)
	if etat == E.CHUTE and gros and v > 3.0: choc_fort = true
	if gros and v > 2.2 and etat == E.CHUTE and Reglages.secousses: get_tree().call_group("camera", "secoue", clampf(v / 14.0, 0, 1))
	v *= mou
	if Reglages.invincible or etat == E.RELEVE: return
	if v > 6.0 and Reglages.gore >= 2 and (b == "head" or v > 7.5):
		if mou == 1.0 and not o is Objet: sang.jet(p, n if n.dot(m.global_position - p) > 0 else -n, v)
		var cote := (m.global_position - p).normalized()
		if randf() < 0.6: sang.tache(m.global_position - cote * 0.03, -cote, randf_range(0.09, 0.17) * (1.4 if Reglages.gore == 3 else 1.0), m)
	if mort: return
	if v > 3.5: degats += (v - 3.5) * (3.0 if b == "head" else 1.6 if gros else 0.8)
	if v > CASSE[b] and not casses.has(m.nom):
		casses[m.nom] = true
		Sons.joue("os", p, 0.95)
		if Reglages.gore >= 2: Sons.joue("sang", p, 0.35 if Reglages.gore == 2 else 0.7)
		if joints.has(m.nom):
			force_musc[m.nom] = 0.0
			# un os casse plie la ou il ne devrait pas
			if not b in ["head", "spine_03", "spine_02"]: regle_limites.call_deferred(m.nom, [0, 12, 30, 55][Reglages.gore])
		var cote2 := " gauche" if m.nom.ends_with("_l") else " droit" if m.nom.ends_with("_r") else ""
		if b == "foot": cote2 = cote2.replace("droit", "droite")
		var t: String = NOMS[b] + cote2 + (" cassées" if b == "spine_03" else " cassée" if b in ["foot", "spine_02"] else " fracturé" if b == "head" else " cassé")
		blessure.emit(t)
		if randf() < 0.7: Sons.joue("voix", membres["head"].global_position, 0.6)
	if (b == "head" and v > 9.0) or (b in ["spine_03", "spine_02", "pelvis"] and v > 14.0) or degats > 60.0:
		mort = true
		Sons.joue("mort", membres["head"].global_position, 0.6)
		mort_subite.emit()
