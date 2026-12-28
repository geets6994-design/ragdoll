class_name Machine extends Node3D
## Engins du terrain de crash-test. "Utiliser" quand on est a cote.
var nom := ""
var genre := ""
var monde: Monde
var t := 0.0
var actif := 0.0
var bras: Node3D
var passager: Perso
var rayon := 1.6
var v_tete := Vector3.ZERO
var tete_av := Vector3.INF
var occupe := false
var auto_:= false

func proche(p: Perso) -> bool: return nom != "" and not occupe and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < rayon and absf(p.global_position.y - global_position.y) < 2.0

func utilise(p: Perso) -> void:
	occupe = true; passager = p; t = 0.0; actif = 1.0
	if genre == "voiture":
		var o := monde.pose("voiture", 0, 0, 0.05)
		var u := global_basis.z
		o.global_transform = Transform3D(Basis(Vector3.UP, atan2(u.x, u.z)), p.global_position - u * 42.0 + Vector3.UP * 0.85)
		o.set_meta("fonce", u); bras = o
		Sons.joue("moteur", o.global_position, 1.0); Sons.joue("pneu", o.global_position, 0.8)
		o.freeze = false; o.sleeping = false; o.repos = 0.2
	elif genre == "canon":
		p.modele.visible = false; p.combat.lache()
	elif genre == "catapulte": p.combat.lache()

func _physics_process(dt: float) -> void:
	t += dt
	match genre:
		"canon":
			if occupe and is_instance_valid(passager):
				var b := global_transform * Vector3(0, 2.05, 2.9)
				if t < 0.9: passager.velocity = Vector3.ZERO; passager.global_position = global_transform * Vector3(0, 0.05, -1.6)
				elif actif > 0.0:
					actif = 0.0
					tire(passager, Transform3D(global_basis, b), (global_basis * Vector3(0, 0.62, 1.0)).normalized() * 25.0)
					passager.modele.visible = true
					Sons.joue("canon", b, 1.0); Armes.eclair(monde, b, global_basis.z)
					var c := Armes.poussiere(Color(0.75, 0.75, 0.75), 60, 0.5, 7.0); monde.add_child(c); c.global_position = b; c.direction = global_basis.z; c.lifetime = 1.6; c.gravity = Vector3(0, 0.6, 0); c.emitting = true
					get_tree().call_group("camera", "secoue", 1.0)
				elif t > 2.0: occupe = false
		"catapulte":
			var a := 0.0
			if occupe and is_instance_valid(passager):
				if t < 0.8: a = 0.0
				elif t < 1.02: a = (t - 0.8) / 0.22
				else: a = maxf(0.0, 1.0 - (t - 1.4) * 0.6)
				bras.rotation.x = -0.02 + a * 1.19
				if actif > 0.0:
					passager.global_position = bras.global_transform * Vector3(0, 0.1, -3.3); passager.velocity = Vector3.ZERO
					if a > 0.76:
						actif = 0.0
						Sons.joue("bois_casse", passager.global_position, 0.8, 0.7)
						tire(passager, passager.global_transform, global_basis * Vector3(0, 14.5, 15.0))
				elif a <= 0.0: occupe = false
			else: bras.rotation.x = -0.02
		"marteau":
			bras.rotation.x = sin(t * 1.35) * 1.15
			var h := bras.global_transform * Vector3(0, -4.7, 0)
			if tete_av != Vector3.INF: v_tete = (h - tete_av) / dt
			tete_av = h
			for q: Perso in get_tree().get_nodes_in_group("persos"):
				if q.etat == Perso.E.DEBOUT and h.distance_to(q.global_position + Vector3.UP * 0.95) < 1.35 and v_tete.length() > 1.5:
					q.percute(v_tete * 1.1 + Vector3.UP * v_tete.length() * 0.25, 2200.0, h); Sons.joue("corps", h, 1.0)
		"trampoline":
			for q: Perso in get_tree().get_nodes_in_group("persos"):
				if q.etat == Perso.E.DEBOUT:
					var d := q.global_position - global_position
					if Vector2(d.x, d.z).length() < rayon * 0.85 and d.y < 0.3 and d.y > -0.8:
						q.combat.lache(); q.velocity.y = 0.0
						q.dir_chute = q.avant(); q.lance_corps(Vector3.UP * 8.2 + q.avant() * 0.4); q.etat = Perso.E.CHUTE; q.etat_change.emit()
						Sons.joue("trampoline", global_position, 0.9)
				elif q.etat == Perso.E.CHUTE:
					var plein := false
					for m: Membre in q.membres.values():
						var d2 := m.global_position - global_position
						if Vector2(d2.x, d2.z).length() < rayon and d2.y < 0.06 and d2.y > -1.0:
							# la toile s'enfonce puis renvoie
							var k := clampf((0.06 - d2.y), 0.0, 0.6)
							m.apply_central_force(Vector3.UP * m.mass * (k * 520.0 - m.linear_velocity.y * (3.0 if m.linear_velocity.y < 0 else -1.5)))
							if m.linear_velocity.y < -2.5: plein = true
					if plein: Sons.joue("trampoline", global_position, 0.7)
		"voiture":
			if occupe and is_instance_valid(bras):
				var o: Objet = bras
				var u: Vector3 = o.get_meta("fonce")
				if t < 4.5 and actif > 0.0:
					o.linear_velocity = Vector3(u.x * 15.0, minf(o.linear_velocity.y, 0.5), u.z * 15.0); o.angular_velocity = Vector3.ZERO
					var dd: Vector3 = passager.centre() - o.global_position
					if dd.dot(u) < 1.2: actif = 0.0; Sons.joue("pneu", o.global_position, 1.0)
				elif t > 9.0: o.queue_free(); occupe = false
			elif occupe: occupe = false

func tire(p: Perso, ou: Transform3D, v: Vector3) -> void:
	p.global_position = ou.origin - Vector3.UP * 0.9
	p.cap = atan2(v.x, v.z); p.modele.transform = Transform3D(Basis(Vector3.UP, p.cap), Vector3.ZERO)
	p.vit_os.clear(); p.applique_pose()
	p.lance_corps(v)
	p.dir_chute = Vector3(v.x, 0, v.z).normalized(); p.t_air = 1.0
	p.etat = Perso.E.CHUTE
	Sons.joue("cri", p.centre(), 0.6)
	p.etat_change.emit()
