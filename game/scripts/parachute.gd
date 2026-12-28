class_name Parachute extends RefCounted
## Chute libre, ouverture, voile, et les ouvertures ratees.
var p: Perso
var phase := "libre"        # libre, ouvre, voile, emmele
var t := 0.0
var gonfle := 0.0
var voile: MeshInstance3D
var tourne := 0.0
var manche := Vector2.ZERO   # x : virage, y : -1 piquer .. +1 freiner
var message := ""
var alt := 0.0
var h_sol := 0.0
var lacet := 0.0
var vz := 0.0

func altitude() -> float:
	var e := p.get_world_3d().direct_space_state
	var c := p.centre()
	var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * 2500.0, 33))
	return c.y - r.position.y if r else c.y

func ouvre() -> void:
	if phase != "libre": return
	var w: float = (p.membres["spine_03"] as Membre).angular_velocity.length()
	t = 0.0
	Sons.joue("para", p.centre(), 1.0)
	voile = MeshInstance3D.new()
	voile.mesh = _maille("parachute")
	voile.top_level = true
	p.get_parent().add_child(voile)
	for s in voile.mesh.get_surface_count():
		var n: String = voile.mesh.surface_get_material(s).resource_name
		var m := StandardMaterial3D.new(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.8
		m.albedo_color = Color(0.86, 0.26, 0.1) if n == "voile" else Color(0.92, 0.9, 0.86) if n == "voile2" else Color(0.8, 0.8, 0.78)
		if n.begins_with("voile"): m.backlight_enabled = true; m.backlight = Color(0.35, 0.2, 0.12)
		voile.set_surface_override_material(s, m)
	lacet = p.cap
	var pel: Vector3 = p.membres["pelvis"].linear_velocity
	if Vector2(pel.x, pel.z).length() > 3.0: lacet = atan2(pel.x, pel.z)
	if w > 3.4: phase = "emmele"; message = "Emmêlé : ouvert en vrille"
	else: phase = "ouvre"; message = ""
	for n in p.joints: p.solidite[n] = maxf(p.solidite[n], 0.95)

static func _maille(n: String) -> Mesh:
	var sc: Node = load("res://assets/lieux/%s.glb" % n).instantiate()
	var m: Mesh = sc.find_children("*", "MeshInstance3D", true, false)[0].mesh
	sc.free()
	return m

func bloc(a: Vector3, w: Vector3) -> void:
	# accelere tout le corps d'un seul tenant : a en m/s2, w en rad/s2
	var c := Vector3.ZERO
	for m: Membre in p.membres.values(): c += m.global_position * m.mass
	c /= 77.0
	for m: Membre in p.membres.values():
		m.apply_central_force((a + w.cross(m.global_position - c)) * m.mass)
		m.apply_torque(w * float(m.get_meta("ip")))

func corps(_q: Perso, dt: float) -> void:
	t += dt
	var ch: Membre = p.membres["spine_03"]
	var pel: Membre = p.membres["pelvis"]
	var v := (ch.linear_velocity * 15.5 + pel.linear_velocity * 11.0) / 26.5
	alt = altitude()
	vz = v.y
	var tot := ch.global_basis * p.rg("spine_03").basis.orthonormalized().inverse()   # modele -> monde
	var sol := false
	for m: Membre in p.membres.values(): if m.au_sol < 0.05: sol = true
	if sol and t > 0.3: atterrit(v); return
	match phase:
		"libre":
			# vitesse limite 54 m/s a plat, 75 en piquant
			var pique := clampf(-manche.y, 0.0, 1.0)
			var vmax := lerpf(54.0, 75.0, pique)
			var air := v - p.vent
			var a := -air * air.length() * 9.81 / (vmax * vmax)
			var cap3 := Vector3(sin(lacet), 0, cos(lacet))
			lacet += -manche.x * dt * 1.5
			a += cap3 * (pique * 9.0 + maxf(0.0, -manche.y) * 3.0) - cap3 * maxf(0.0, manche.y) * 6.0
			var w := Vector3.ZERO
			if tourne <= 0.0:
				# a plat ventre, bras et jambes ecartes
				var bas := (Vector3.DOWN + cap3 * pique * -0.6).normalized()
				var tete := (cap3 + Vector3.DOWN * pique * 0.9).normalized()
				w = tot.z.cross(bas) * 16.0 + tot.y.cross(tete) * 12.0 + Vector3.UP.cross(cap3) * manche.x * 0.0 - ch.angular_velocity * 5.0
				w += cap3 * manche.x * 5.0
			else:
				tourne -= dt
				w = (tot.x * 9.0 + tot.y * 6.0) - ch.angular_velocity * 0.6
			bloc(a, w)
			pose_chute_libre(dt, 0.75 if tourne <= 0.0 else 0.12)
		"ouvre":
			gonfle = minf(1.0, gonfle + dt / 1.9)
			suspend(dt, gonfle)
			if gonfle >= 1.0: phase = "voile"
		"voile": suspend(dt, 1.0)
		"emmele":
			gonfle = minf(0.16, gonfle + dt * 0.4)
			var air2 := v - p.vent
			bloc(-air2 * air2.length() * 9.81 / (36.0 * 36.0), tot.y * 2.5 * sin(t * 1.7) - ch.angular_velocity * 0.8)
			pose_chute_libre(dt, 0.3 + 0.25 * sin(t * 9.0))
	place_voile(dt, tot)

func suspend(dt: float, g: float) -> void:
	var ch: Membre = p.membres["spine_03"]
	var pel: Membre = p.membres["pelvis"]
	lacet += -manche.x * dt * 0.95 * g
	var av := Vector3(sin(lacet), 0, cos(lacet))
	var frein := clampf(manche.y, 0.0, 1.0); var pique := clampf(-manche.y, 0.0, 1.0)
	var vh := lerpf(lerpf(9.5, 14.0, pique), 4.2, frein)
	var bas := lerpf(lerpf(5.0, 8.5, pique), 3.0, frein)
	if frein > 0.6 and alt < 7.0: bas = 1.5; vh = 3.0        # l'arrondi avant de toucher
	bas += absf(manche.x) * 1.6
	var vt := av * vh + Vector3.DOWN * lerpf(54.0, bas, sqrt(g)) + p.vent * 0.3
	var v := ch.linear_velocity
	var a := ((vt - v) * lerpf(1.1, 2.4, g)).limit_length(lerpf(26.0, 34.0, g)) + Vector3.UP * 9.81
	var F := a * 77.0
	# deux suspentes aux epaules : le corps pend et se balance vraiment
	var tot := ch.global_basis * p.rg("spine_03").basis.orthonormalized().inverse()
	for s in [1.0, -1.0]:
		var pt := tot * Vector3(s * 0.15, 0.13, -0.02)
		ch.apply_force(F * 0.5 * (1.0 - s * manche.x * 0.12), pt)
	ch.apply_torque(tot.z.cross(av) * Vector3(0, 1, 0) * 30.0 * g - ch.angular_velocity * 7.0)
	for m: Membre in p.membres.values(): m.apply_central_force(-(m.linear_velocity - v) * m.mass * 0.9)
	for n in p.joints:
		var b: String = p.infos_j[n].b
		var sg := 1.0 if n.ends_with("_l") else -1.0
		match b:
			"upperarm": p.pointe(n, (tot * Vector3(sg * 0.5, 1.0 - maxf(0.0, frein * 0.9) - maxf(0.0, -sg * manche.x) * 0.8, 0.25)).normalized(), 10.0, 0.7, dt)
			"lowerarm": p.muscle(n, p.rel_modele(n, Quaternion(Vector3.RIGHT, -0.7 - frein)), 9.0, 0.6, dt)
			"thigh": p.muscle(n, p.rel_modele(n, Quaternion(Vector3.RIGHT, -0.75 if alt < 9.0 else -0.22 - 0.1 * sin(t * 1.3 + sg))), 8.0, 0.55, dt)
			"calf": p.muscle(n, p.rel_modele(n, Quaternion(Vector3.RIGHT, 0.55 if alt < 9.0 else 0.35)), 8.0, 0.5, dt)
			"head": p.muscle(n, p.rel_modele(n, Quaternion(Vector3.RIGHT, 0.3 if alt < 60.0 else 0.05)), 10.0, 0.7, dt)
			_: p.muscle(n, p.repos_rel[n], 8.0, 0.4, dt)
	p.poing = {"_l": 0.9, "_r": 0.9}

func pose_chute_libre(dt: float, k: float) -> void:
	for n in p.joints:
		var b: String = p.infos_j[n].b
		var sg := 1.0 if n.ends_with("_l") else -1.0
		var tremble := sin(t * 23.0 + sg * 2.0) * 0.06
		var q := Quaternion.IDENTITY
		match b:
			"upperarm": q = Quaternion(Vector3.UP, sg * (-0.25 + tremble)) * Quaternion(Vector3.BACK, sg * (1.0 + 0.25 * manche.y))
			"lowerarm": q = Quaternion(Vector3.UP, sg * -0.9)
			"thigh": q = Quaternion(Vector3.RIGHT, 0.12 + tremble) * Quaternion(Vector3.BACK, sg * 0.28)
			"calf": q = Quaternion(Vector3.RIGHT, 0.75 + tremble * 1.5)
			"spine_02", "spine_03": q = Quaternion(Vector3.RIGHT, -0.16)
			"head": q = Quaternion(Vector3.RIGHT, -0.4)
			"foot": q = Quaternion(Vector3.RIGHT, 0.4)
		p.muscle(n, p.rel_modele(n, q), 11.0, k, dt)
	p.poing = {"_l": 0.1, "_r": 0.1}

func place_voile(dt: float, tot: Basis) -> void:
	if not voile: return
	var ch: Membre = p.membres["spine_03"]
	var av := Vector3(sin(lacet), 0, cos(lacet))
	var haut := (Vector3.UP * 9.81 + (ch.linear_velocity.normalized() * -1.0) * 3.0 * (1.0 - gonfle) + av.cross(Vector3.UP) * -manche.x * 3.4).normalized()
	if phase == "emmele": haut = (-ch.linear_velocity.normalized() + Vector3(sin(t * 5.0), 0, cos(t * 6.1)) * 0.12).normalized()
	var x := haut.cross(av).normalized()
	var B := Basis(x, haut, x.cross(haut)).orthonormalized()
	var bat := 1.0 + sin(t * 31.0) * 0.04 * (1.6 - gonfle)
	var e := Vector3(lerpf(0.06, 1.0, gonfle) * bat, lerpf(0.75, 1.0, minf(1.0, gonfle * 3.0)), lerpf(0.12, 1.0, gonfle))
	var but := Transform3D(B.scaled_local(e), ch.global_position + tot * Vector3(0, 0.12, -0.03) + haut * 5.75 * e.y)
	voile.global_transform = but

func atterrit(v: Vector3) -> void:
	var dur := absf(v.y)
	message = "Atterrissage parfait" if phase == "voile" and dur < 3.2 else "Atterrissage" if phase == "voile" else message if message != "" else "Pas de parachute" if phase == "libre" else "Ouvert trop bas"
	p.pilote = null
	p.t_sol = 0.0
	fini = true
	Sons.joue("tissu", p.centre(), 0.7)
	if voile:
		var t0 := voile.global_transform
		var av := Vector3(sin(lacet), 0, cos(lacet))
		var y := p.centre().y
		var fin := Transform3D(Basis(Vector3.UP, lacet) * Basis(Vector3.RIGHT, 0.12), Vector3(t0.origin.x, y + 0.15, t0.origin.z) + av * 4.2)
		var tw := voile.create_tween()
		tw.tween_method(func(k: float):
			var b := t0.interpolate_with(fin, k); b.basis = b.basis.orthonormalized() * Basis.from_scale(Vector3(1.0, lerpf(1.0, 0.05, k), 1.0)); voile.global_transform = b, 0.0, 1.0, 1.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	p.etat_change.emit()
var fini := false

func nettoie() -> void:
	if voile and is_instance_valid(voile): voile.queue_free()
	voile = null
