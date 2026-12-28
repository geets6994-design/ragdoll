class_name Objet extends RigidBody3D
## Meuble ou objet : bruits de choc selon la matiere, casse en vrais morceaux.
static var infos := {}
static var cache := {}
static var morceaux: Array[RigidBody3D] = []
const SEUIL := {"bois": 5.2, "verre": 3.0, "ceramique": 2.6}
const BRUIT := {"bois": "bois", "verre": "verre", "ceramique": "ceramique", "metal": "metal", "tissu": "tissu", "carton": "carton",
	"plastique": "plastique", "caoutchouc": "tissu", "beton": "beton", "voiture": "voiture"}
var type := ""
var matiere := ""
var v_avant := Vector3.ZERO
var w_avant := Vector3.ZERO
var seuil := 1e9
var casse := false
var repos := 0.6
var petit := false
var porte := false

static func info(t: String) -> Dictionary:
	if infos.is_empty():
		infos = JSON.parse_string(FileAccess.get_file_as_string("res://assets/objets/objets.json"))
	return infos[t]

static func hull(pts: Array) -> ConvexPolygonShape3D:
	var a := PackedVector3Array()
	for p in pts: a.append(Vector3(p[0], p[1], p[2]))
	var s := ConvexPolygonShape3D.new()
	s.points = a
	s.margin = 0.004
	return s

static func maillages(t: String) -> Dictionary:
	if not cache.has(t):
		var d := {}
		var sc: Node = load("res://assets/objets/%s.glb" % t).instantiate()
		for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false): d[String(m.name)] = m.mesh
		if t.begins_with("vitre"):
			for q in d.values(): q.surface_set_material(0, Matieres.verre())
		sc.free()
		cache[t] = d
	return cache[t]

static func cree(t: String, fixe := false) -> Objet:
	var o := Objet.new()
	var i := info(t)
	o.type = t
	o.matiere = i.matiere
	o.mass = i.masse
	var m := MeshInstance3D.new()
	m.mesh = maillages(t).values()[0]
	o.add_child(m)
	for h in i.coques:
		var c := CollisionShape3D.new()
		c.shape = hull(h)
		o.add_child(c)
	if i.morceaux.size() > 0: o.seuil = SEUIL[i.matiere]
	if t == "vitre": o.seuil = 1.6
	if t in ["table", "table_basse", "chaise"]: o.seuil = 3.2 if t == "table" else 2.3
	o.freeze = fixe
	o.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	if t == "pistolet": o.habille_pistolet()
	if t == "voiture":
		# vraie carrosserie, au hasard parmi trois
		var n: String = ["voiture", "voiture", "taxi", "epave"][randi() % 4]; var sc: Node3D = load("res://assets/modeles/%s.glb" % n).instantiate()
		o.add_child(sc); m.visible = false; sc.position.y = -float(i.taille[1]) * 0.5; o.set_meta("modele", n)
	o.commun()
	return o

var parts := {}
func habille_pistolet() -> void:
	# vraies pieces mobiles a la place du bloc
	var sc: Node3D = load("res://assets/objets/pistolet_pieces.glb").instantiate()
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		m.owner = null; m.get_parent().remove_child(m); add_child(m)
		m.scale = Vector3.ONE * 1.05; m.position = Vector3(-0.063, -0.0135, 0.0) * 1.05
		parts[String(m.name)] = [m, m.position]
	sc.free()
	for c in get_children(): if c is MeshInstance3D and not String(c.name) in parts: c.visible = false

func pieces(recul: float, _tir: bool) -> void:
	if parts.is_empty(): return
	var k := sin(clampf((recul - 0.55) / 0.45, 0.0, 1.0) * PI) if recul > 0.55 else 0.0
	(parts["glissiere"][0] as Node3D).position = (parts["glissiere"][1] as Vector3) + Vector3(-0.034 * k, 0, 0)
	(parts["detente"][0] as Node3D).position = (parts["detente"][1] as Vector3) + Vector3(-0.005 * clampf(recul * 2.0, 0, 1), 0, 0)
	(parts["chien"][0] as Node3D).position = (parts["chien"][1] as Vector3) + Vector3(-0.004 * k, -0.004 * k, 0)

func taille_objet() -> Vector3:
	if petit: return Vector3.ONE * clampf(pow(mass / 500.0, 0.333), 0.05, 0.6)
	var a: Array = info(type).taille
	return Vector3(a[0], a[1], a[2])

func commun() -> void:
	add_to_group("flottants")
	collision_layer = 2
	collision_mask = 1 | 2 | 4 | 8 | 32
	contact_monitor = true
	max_contacts_reported = 4
	var p := PhysicsMaterial.new()
	p.friction = {"tissu": 0.9, "metal": 0.45, "caoutchouc": 1.0, "verre": 0.3}.get(matiere, 0.6)
	p.bounce = {"caoutchouc": 0.45, "tissu": 0.0, "metal": 0.12}.get(matiere, 0.08)
	physics_material_override = p
	angular_damp = 0.4
	linear_damp = 0.03

func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	repos -= s.step
	if repos < 0.0 and not casse:
		var pire := 0.0
		var pp := Vector3.ZERO
		for i in s.get_contact_count():
			var o := s.get_contact_collider_object(i)
			var p := s.get_contact_collider_position(i)
			var vb := Vector3.ZERO
			if o is Objet or o is Membre: vb = o.v_avant
			var v := absf((v_avant + w_avant.cross(p - s.transform.origin) - vb).dot(s.get_contact_local_normal(i)))
			if v > pire: pire = v; pp = p
			if o is Perso and v > 2.0 and not porte: o.percute.call_deferred(v_avant, v * mass * 1.15, p)
		if pire > 0.7:
			choque(pire, pp)
	v_avant = s.linear_velocity
	w_avant = s.angular_velocity

func choque(v: float, p: Vector3) -> void:
	if casse: return
	if v > seuil:
		casse = true
		eclate.call_deferred(p, v)
	elif v > 0.9:
		repos = 0.09
		var son: String = BRUIT[matiere]
		if type in ["vitre", "tele"]: son = "bois"
		Sons.joue(son, p, clampf(v / 7.0, 0.05, 1.0) * (0.25 if petit else 0.9), clampf(1.5 - mass / 40.0, 0.75, 1.4))

func eclate(p: Vector3, v: float) -> void:
	var i := info(type)
	Sons.joue({"bois": "bois_casse", "verre": "verre", "ceramique": "ceramique"}[matiere], p, clampf(v / 6.0, 0.4, 1.0))
	var ms := maillages(type + "_casse")
	var limite := 45 if Reglages.mobile else 160
	for k in i.morceaux:
		var r := Objet.new()
		r.type = type
		r.petit = true
		r.matiere = matiere
		r.mass = maxf(k.masse, 0.12)
		var m := MeshInstance3D.new()
		m.mesh = ms[k.nom]
		r.add_child(m)
		var c := CollisionShape3D.new()
		c.shape = hull(k.coque)
		r.add_child(c)
		r.commun()
		var l := Vector3(k.pos[0], k.pos[1], k.pos[2])
		get_parent().add_child(r)
		r.global_transform = global_transform * Transform3D(Basis(), l)
		var d := r.global_position - p
		var base := Vector3.ZERO if freeze else linear_velocity + angular_velocity.cross(r.global_position - global_position)
		r.linear_velocity = base + d.normalized() * v * 0.22 * exp(-d.length() * 1.6) + Vector3(randf_range(-0.4, 0.4), randf_range(0, 0.6), randf_range(-0.4, 0.4))
		r.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
		morceaux.append(r)
	while morceaux.size() > limite:
		var vieux = morceaux.pop_front()
		if is_instance_valid(vieux): vieux.queue_free()
	queue_free()
