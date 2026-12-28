class_name Armes
## Trajectoire des balles, eclair, impacts.
const RAYON := {"head": 0.115, "spine_03": 0.185, "spine_02": 0.165, "pelvis": 0.175, "upperarm": 0.06, "lowerarm": 0.052, "hand": 0.05, "thigh": 0.092, "calf": 0.066, "foot": 0.07}
const DEMI := {"head": 0.04, "upperarm": 0.12, "lowerarm": 0.11, "thigh": 0.17, "calf": 0.18, "foot": 0.07, "hand": 0.04, "spine_03": 0.06, "spine_02": 0.05, "pelvis": 0.04}

static func touche_perso(p: Perso, a: Vector3, d: Vector3, marge := 1.0) -> Array:
	# segment le plus proche de la ligne de tir : [distance, zone, point] ou []
	var best := []
	for n in p.membres:
		var b: String = n.trim_suffix("_l").trim_suffix("_r") if n != "pelvis" else n
		var m: Membre = p.membres[n]
		var t := Transform3D()
		if p.etat in [Perso.E.CHUTE, Perso.E.TREBUCHE]: t = m.global_transform
		else: t = p.sk.global_transform * p.sk.get_bone_global_pose(m.os) * m.vers_os.affine_inverse()
		var ax := (t.basis * (p.infos_j[n].l_loc as Vector3)).normalized() if p.infos_j.has(n) else t.basis.y.normalized()
		var c: Vector3 = t.origin
		var q := Geometry3D.get_closest_points_between_segments(a, a + d * 220.0, c - ax * float(DEMI[b]), c + ax * float(DEMI[b]))
		if q[0].distance_to(q[1]) < float(RAYON[b]) * marge:
			var l := a.distance_to(q[0]) - float(RAYON[b])
			if best.is_empty() or l < best[0]: best = [l, n, q[0] - d * float(RAYON[b]) * 0.8]
	return best

static func prevoit(de: Perso, a: Vector3, d: Vector3) -> Array:
	# [distance, zone, point, personnage] si la balle va toucher quelqu'un sans rien traverser
	var ex: Array[RID] = [de.get_rid()]
	if de.combat.porte_objet: ex.append(de.combat.porte_objet.get_rid())
	var r := de.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 220.0, 35, ex))
	var mur: float = a.distance_to(r.position) if r else 999.0
	var t := []
	for p: Perso in de.get_tree().get_nodes_in_group("persos"):
		if p == de: continue
		var x := touche_perso(p, a, d)
		if not x.is_empty() and x[0] < mur and (t.is_empty() or x[0] < t[0]): t = [x[0], x[1], x[2], p]
	return t

static func douille(ou: Node, T: Transform3D) -> void:
	var r := RigidBody3D.new(); r.mass = 0.05; r.collision_layer = 0; r.collision_mask = 33
	var c := CollisionShape3D.new(); var cs := CylinderShape3D.new(); cs.radius = 0.006; cs.height = 0.02; c.shape = cs; r.add_child(c)
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.0048; cm.bottom_radius = 0.0052; cm.height = 0.019; cm.radial_segments = 14
	var mt := StandardMaterial3D.new(); mt.metallic = 1.0; mt.roughness = 0.25; mt.albedo_color = Color(0.86, 0.66, 0.32); cm.material = mt; m.mesh = cm; r.add_child(m)
	ou.add_child(r); r.global_transform = Transform3D(T.basis.orthonormalized() * Basis(Vector3.BACK, PI / 2), T * Vector3(0.02, 0.066, 0.012))
	r.linear_velocity = T.basis.orthonormalized() * Vector3(randf_range(-0.7, -0.2), randf_range(1.6, 2.3), randf_range(1.0, 1.7)); r.angular_velocity = Vector3(randf_range(-30, 30), randf_range(-30, 30), randf_range(-30, 30))
	r.contact_monitor = true; r.max_contacts_reported = 1
	r.body_entered.connect(func(_b): Sons.joue("douille", r.global_position, 0.3); r.contact_monitor = false, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	ou.get_tree().create_timer(14.0).timeout.connect(func(): if is_instance_valid(r): r.queue_free())
	var f := poussiere(Color(0.75, 0.75, 0.75, 0.25), 10, 0.09, 0.8); ou.add_child(f); f.global_position = T * Vector3(0.14, 0.05, 0); f.direction = T.basis.x; f.gravity = Vector3(0, 0.4, 0); f.lifetime = 1.1; f.emitting = true
	(f.mesh as SphereMesh).material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

static func trace(de: Perso, a: Vector3, d: Vector3) -> void:
	var e := de.get_world_3d().direct_space_state
	var exclus: Array[RID] = [de.get_rid()]
	if de.combat.porte_objet: exclus.append(de.combat.porte_objet.get_rid())
	for i in 5:
		var q := PhysicsRayQueryParameters3D.create(a, a + d * 220.0, 1 | 2 | 32, exclus)
		var r := e.intersect_ray(q)
		var mur: float = a.distance_to(r.position) if r else 999.0
		var qui: Perso = null
		var t := []
		for p: Perso in de.get_tree().get_nodes_in_group("persos"):
			if p == de: continue
			var x := touche_perso(p, a, d)
			if not x.is_empty() and x[0] < mur and (t.is_empty() or x[0] < t[0]): t = x; qui = p
		if qui:
			qui.balle(t[1], t[2], d, de); return
		if r.is_empty(): return
		var o = r.collider
		if o is Objet:
			exclus.append(o.get_rid())
			o.sleeping = false
			if not o.freeze: o.apply_impulse(d * minf(5.0, o.mass * 2.5), r.position - o.global_position)
			var traverse: bool = o.matiere in ["verre", "ceramique", "carton", "tissu", "plastique"]
			o.choque(8.0, r.position)
			if o.matiere == "metal": Sons.joue("ricochet", r.position, 0.7)
			if traverse: a = r.position + d * 0.02; continue
			if not o.casse: trou(o, r.position, r.normal)
			return
		impact(de, r.position, r.normal, String(o.get_meta("matiere", "beton")))
		return

static func impact(de: Perso, p: Vector3, n: Vector3, mat: String) -> void:
	trou(de.get_parent(), p, n)
	Sons.joue("ricochet" if mat in ["metal", "beton"] and randf() < 0.6 else "beton", p, 0.6)
	var c := poussiere(Color(0.62, 0.58, 0.52) if mat != "herbe" else Color(0.25, 0.2, 0.12), 16)
	de.get_parent().add_child(c)
	c.global_position = p + n * 0.03
	c.direction = n
	c.emitting = true

static func poussiere(col: Color, nb: int, taille := 0.03, v := 2.6) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.one_shot = true; c.explosiveness = 0.95; c.amount = nb; c.lifetime = 0.7
	c.spread = 45; c.initial_velocity_min = 0.4; c.initial_velocity_max = v; c.damping_min = 2.0; c.damping_max = 4.0
	c.gravity = Vector3(0, -4, 0)
	var s := SphereMesh.new(); s.radius = taille * 0.4; s.height = taille * 0.8; s.radial_segments = 6; s.rings = 3
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 1.0
	s.material = m; c.mesh = s
	c.finished.connect(c.queue_free)
	return c

static func trou(sur: Node3D, p: Vector3, n: Vector3) -> void:
	var d := Decal.new()
	d.texture_albedo = load("res://assets/textures/trou.png")
	d.size = Vector3(0.09, 0.12, 0.09); d.cull_mask = 1
	sur.add_child(d)
	d.add_to_group("trous")
	var y := n.normalized(); var x := y.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	d.global_transform = Transform3D(Basis(x, y, x.cross(y)), p)
	var l := sur.get_tree().get_nodes_in_group("trous")
	if l.size() > (12 if Reglages.mobile else 40): l[0].queue_free()

static func eclair(ou: Node, p: Vector3, d: Vector3) -> void:
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.74, 0.4); l.light_energy = 2.2; l.omni_range = 5.0
	ou.add_child(l); l.global_position = p + d * 0.1
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.26, 0.26)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.albedo_texture = load("res://assets/textures/eclair.png")
	q.material = mt; m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ou.add_child(m); m.global_position = p + d * 0.06
	ou.get_tree().create_timer(0.05).timeout.connect(func():
		if is_instance_valid(l): l.queue_free()
		if is_instance_valid(m): m.queue_free())
