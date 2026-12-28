extends Node
## Bancs d'essai : godot --path game -- --test nom
var main: Node
func _ready() -> void:
	main = get_parent()
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	call.call_deferred(a[a.find("--test") + 1])
func pas(n: int) -> void:
	for i in n: await get_tree().physics_frame
func photo(n: String) -> void:
	# boucle de rendu coupee hors photo : necessite --fixed-fps
	RenderingServer.render_loop_enabled = true
	var t := Time.get_ticks_msec()
	for i in 3: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	print("photo ", n, " ", Time.get_ticks_msec() - t, " ms")
	get_viewport().get_texture().get_image().save_jpg("/tmp/t_%s.jpg" % n, 0.9)
func charge_only() -> void:
	for m in ["entrepot", "immeuble"]:
		print("charge ", m, " ", Time.get_ticks_msec())
		await main.charge(m)
		print("charge fait ", Time.get_ticks_msec())
		await pas(240)
		var n := 0
		for o in main.monde.objets.get_children(): if o is Objet and not o.freeze and o.linear_velocity.length() > 0.2: n += 1
		print(m, " objets ", main.monde.objets.get_child_count(), " encore en mouvement ", n, " perso y ", main.perso.global_position.y)
	get_tree().quit()
func limites() -> void:
	# tire chaque articulation dans les deux sens et mesure l'angle atteint
	await main.charge("entrepot")
	var p: Perso = main.perso
	p.set_physics_process(false)
	for o in main.monde.objets.get_children(): o.queue_free()
	for n in ["calf_l", "lowerarm_l", "lowerarm_r", "thigh_l", "thigh_r", "upperarm_l", "upperarm_r", "head", "spine_03", "foot_l"]:
		var R := []
		for axe in [Vector3.RIGHT, Vector3.BACK]:
			for s in [1.0, -1.0]:
				p.revivre(Vector3(0, 3.0, 2)); p.set_physics_process(false)
				for o in p.suivis: p.pose[o] = p.sk.get_bone_rest(p.os_id[o]).basis.get_rotation_quaternion()
				p.applique_pose(); p.lance_corps()
				p.set_physics_process(false)
				for m in p.membres.values(): m.gravity_scale = 0; m.linear_velocity = Vector3.ZERO; m.angular_velocity = Vector3.ZERO; m.collision_mask = 0; m.collision_layer = 0
				var c: Membre = p.membres[n]
				for i in 150:
					var bp := c.parent.global_basis * p.rg(c.parent.nom).basis.orthonormalized().inverse()
					var t: Vector3 = bp * axe * s * p.infos_j[n].I * 60.0
					c.apply_torque(t); c.parent.apply_torque(-t)
					for m in p.membres.values(): m.angular_velocity *= 0.9
					await get_tree().physics_frame
				var q := (c.parent.global_basis.get_rotation_quaternion().inverse() * c.global_basis.get_rotation_quaternion())
				var bp2 := p.rg(c.parent.nom).basis.get_rotation_quaternion()
				var r := bp2 * q * (p.repos_rel[n] as Quaternion).inverse() * bp2.inverse()
				if r.w < 0: r = -r
				var v := r.get_axis() * rad_to_deg(r.get_angle())
				R.append("%s%s -> (%d,%d,%d)" % ["x" if axe == Vector3.RIGHT else "z", "+" if s > 0 else "-", v.x, v.y, v.z])
		print(n, "  ", "  ".join(R))
	get_tree().quit()
func vues() -> void:
	Reglages.qualite = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2; Reglages.applique()
	get_viewport().msaa_3d = Viewport.MSAA_2X
	for m in ["entrepot", "immeuble"]:
		print("charge ", m, " ", Time.get_ticks_msec())
		await main.charge(m)
		print("charge fait ", Time.get_ticks_msec())
		await pas(40)
		main.cam.set_process(false)
		var L: Array = {"entrepot": [[Vector3(-1.0, 2.2, 8.5), Vector3(-3, 0.9, -1)], [Vector3(-0.8, 1.55, 1.4), Vector3(-2.2, 1.35, 3.4)], [Vector3(-9, 3.4, 9), Vector3(5, 1.6, -4)]],
			"immeuble": [[Vector3(1.5, 35.2, -4.5), Vector3(1.5, 33.5, 5)], [Vector3(-13, 14, 27), Vector3(0, 17, 6)], [Vector3(6, 1.8, 17.5), Vector3(-4, 4.5, 8)]]}[m]
		for i in L.size():
			main.cam.cam.global_position = L[i][0]; main.cam.cam.look_at(L[i][1])
			await get_tree().process_frame
			await photo("%s%d" % [m, i])
	get_tree().quit()
func film(nom: String, n: int, pasf: int, cam_rel: Vector3) -> void:
	# n images, une tous les pasf pas de physique ; la camera suit le corps
	var p: Perso = main.perso
	for i in n:
		var c := p.centre(); c.y = maxf(c.y, p.monde_y + 0.35)
		main.cam.cam.global_position = c + cam_rel; main.cam.cam.look_at(c)
		await photo("%s_%d" % [nom, i])
		await pas(pasf)
func etat_txt(p: Perso) -> String:
	var pel: Membre = p.membres["pelvis"]
	return "etat %d t %.2f bassin %.2f tete %.2f v %.2f casses %s mort %s degats %.1f" % [p.etat, p.t_etat, pel.global_position.y, p.membres["head"].global_position.y, pel.linear_velocity.length(), p.casses.keys(), p.mort, p.degats]
func chutes() -> void:
	# sans image : chiffres seulement
	await main.charge("entrepot")
	var p: Perso = main.perso
	p.blessure.connect(func(t: String) -> void: print("      >> ", t))
	for mode in 3:
		for act in ["tomber", "trebucher"]:
			for v in [0.0, 1.0, 2.0]:
				Reglages.chute = mode
				p.revivre(Vector3(8, 0.02, -2), -PI / 2); p.entree = Vector2(-1, 0) if v > 0 else Vector2.ZERO; p.courir = v > 1
				await pas(150)
				var x0 := p.global_position
				if act == "tomber": p.tomber()
				else: p.trebucher()
				p.entree = Vector2.ZERO
				var tb := -1.0; var vmax := 0.0
				for i in 480:
					await get_tree().physics_frame
					for m in p.membres.values(): vmax = maxf(vmax, m.linear_velocity.length())
					if tb < 0 and p.membres["spine_03"].global_position.y < 0.35: tb = i / 120.0
				var et := 0.0
				for j in p.joints: et = maxf(et, (p.membres[j].global_transform * (p.membres[j].vers_os.origin)).distance_to(p.membres[j].parent.global_transform * (p.membres[j].parent.vers_os * (p.rg(p.membres[j].parent.nom).affine_inverse() * p.rg(j).origin))))
				print("mode %d %-9s v%d au sol en %.2fs dist %.2f vmax %.1f ecart %.3f | " % [mode, act, v, tb, x0.distance_to(p.membres["pelvis"].global_position), vmax, et], etat_txt(p))
	get_tree().quit()
func films() -> void:
	Reglages.qualite = 0; Reglages.applique(); Reglages.secousses = false
	await main.charge("entrepot")
	main.cam.set_process(false)
	main.monde.soleil.rotation_degrees = Vector3(-60, 150, 0)
	var p: Perso = main.perso
	var L := OS.get_environment("L").split(",")
	for q in L:
		var a := q.split(":")   # nom:action:vitesse:mode:pas:n
		seed(int(a[6]) if a.size() > 6 else 1)
		Reglages.chute = int(a[3])
		p.revivre(Vector3(2.5, 0.02, -0.8), -PI / 2); p.phase = 0.0
		p.entree = Vector2(-1, 0) if float(a[2]) > 0 else Vector2.ZERO; p.courir = float(a[2]) > 1
		await pas(90)
		if a[1] == "tomber": p.tomber()
		else: p.trebucher()
		p.entree = Vector2.ZERO
		await film(a[0], int(a[5]), int(a[4]), Vector3(0.6, 0.5, 2.9))
	get_tree().quit()
func jambes() -> void:
	await main.charge("entrepot")
	var p: Perso = main.perso
	Reglages.chute = 0
	for v in [1.0, 2.0]:
		p.revivre(Vector3(9, 0.02, -2.5), -PI / 2); p.entree = Vector2(-1, 0); p.courir = v > 1
		await pas(110); seed(3); p.trebucher(); p.entree = Vector2.ZERO
		for i in 130:
			await get_tree().physics_frame
			if i % 8: continue
			var R := []
			for s in ["_l", "_r"]:
				var m: Membre = p.membres["thigh" + s]
				var l: Vector3 = m.global_basis * (p.infos_j["thigh" + s].l_loc as Vector3)
				R.append("cuisse%s %d but %d pied %.2f/%.2f" % [s, rad_to_deg(atan2(l.dot(p.dir_chute), -l.y)), p.dbg.get(s, 0), (p.membres["foot" + s].global_position - p.membres["pelvis"].global_position).dot(p.dir_chute), p.membres["foot" + s].global_position.y])
			var tz: Vector3 = p.membres["pelvis"].global_basis * p.rg("pelvis").basis.orthonormalized().inverse() * Vector3.UP
			print("v%d t%.2f e%d %s | %s | bassin y %.2f incl %d v %.1f" % [v, i / 120.0, p.etat, R[0], R[1], p.membres["pelvis"].global_position.y, rad_to_deg(atan2(tz.dot(p.dir_chute), tz.y)), p.membres["pelvis"].linear_velocity.length()])
	get_tree().quit()
func couple() -> void:
	await main.charge("entrepot")
	var p: Perso = main.perso
	for cas in ["tout", "nu", "sans_limites", "iter"]:
		p.revivre(Vector3(0, 3, 2)); await pas(2); p.revivre(Vector3(0, 3, 2)); p.lance_corps(); p.set_physics_process(false)
		for m in p.membres.values():
			m.gravity_scale = 0; m.linear_velocity = Vector3.ZERO; m.angular_velocity = Vector3.ZERO; m.collision_mask = 0; m.collision_layer = 0
		if cas == "sans_limites": for n in p.joints: p.regle_limites(n, 60)
		var R := []
		for i in 60:
			for n in p.joints: p.muscle(n, p.rel_modele(n, Quaternion(Vector3.RIGHT, -1.4)) if n == "thigh_l" else p.repos_rel[n], 19, 0.0 if cas == "nu" and n != "thigh_l" else 1.0, 1 / 120.0)
			await get_tree().physics_frame
			if i % 6 == 0:
				var l: Vector3 = p.membres["pelvis"].global_basis.inverse() * (p.membres["thigh_l"].global_basis * (p.infos_j["thigh_l"].l_loc as Vector3))
				var l0: Vector3 = p.repos_rel["thigh_l"] * (p.infos_j["thigh_l"].l_loc as Vector3)
				R.append("%d(%.1f)" % [rad_to_deg(l.angle_to(l0)), p.membres["thigh_l"].angular_velocity.length()])
		print(cas, " I=%.2f " % p.infos_j["thigh_l"].I, " ".join(R))
	get_tree().quit()
func couple2() -> void:
	await main.charge("entrepot")
	var p: Perso = main.perso
	for n in ["thigh_l", "calf_l", "upperarm_l"]: print(n, " l_loc ", p.infos_j[n].l_loc, " inertie ", p.membres[n].inertia)
	await pas(2); p.revivre(Vector3(0, 3, 2)); p.lance_corps(); p.set_physics_process(false)
	for m in p.membres.values():
		m.gravity_scale = 0; m.linear_velocity = Vector3.ZERO; m.angular_velocity = Vector3.ZERO; m.collision_mask = 0; m.collision_layer = 0
	for i in 40:
		for n in p.joints: p.muscle(n, p.rel_modele(n, Quaternion(Vector3.RIGHT, -1.4)) if n == "thigh_l" else p.repos_rel[n], 19, 1.0, 1 / 120.0)
		await get_tree().physics_frame
		var c: Membre = p.membres["thigh_l"]
		var l: Vector3 = c.global_basis * (p.infos_j["thigh_l"].l_loc as Vector3)
		var pi: Membre = p.membres["pelvis"]
		var q := pi.global_basis.get_rotation_quaternion() * p.rel_modele("thigh_l", Quaternion(Vector3.RIGHT, -1.4)) * c.global_basis.get_rotation_quaternion().inverse()
		if q.w < 0: q = -q
		var e := q.get_axis() * q.get_angle()
		if i % 3 == 0: print(i, " err ", e.snapped(Vector3.ONE * 0.01), " l ", l.snapped(Vector3.ONE * 0.01), " w ", c.angular_velocity.snapped(Vector3.ONE * 0.1), " wbassin ", pi.angular_velocity.snapped(Vector3.ONE * 0.1), " wtronc ", p.membres["spine_02"].angular_velocity.snapped(Vector3.ONE * 0.1), " wmollet ", p.membres["calf_l"].angular_velocity.snapped(Vector3.ONE * 0.1))
	get_tree().quit()
func situations() -> void:
	var F := OS.get_environment("FILM")
	if F != "": Reglages.qualite = 0; Reglages.applique()
	Reglages.chute = 0; Reglages.invincible = false; Reglages.gore = 3; Reglages.secousses = false
	# nom, map, depart, cap, courir, action, apres (pas), camera, espacement, images
	for c in [["toit", "immeuble", Vector3(5, 33.03, 3.0), 0.0, true, "", 0, Vector3(3.4, 1.6, 2.6), 26, 12],
			["toit2", "immeuble", Vector3(-7.5, 33.03, 3.5), 0.0, false, "trebucher", 190, Vector3(3.4, 1.6, 2.6), 26, 12],
			["escalier", "entrepot", Vector3(7.0, 3.23, -5.5), -PI / 2, true, "trebucher", 62, Vector3(0.5, 1.2, 4.6), 22, 12],
			["vitre", "entrepot", Vector3(5.38, 0.03, 0.9), 0.0, true, "", 0, Vector3(3.0, 0.9, 2.2), 14, 12],
			["table", "entrepot", Vector3(-4.2, 0.03, 4.4), PI, true, "trebucher", 60, Vector3(3.2, 1.0, 1.6), 16, 12],
			["releve", "entrepot", Vector3(-1.0, 0.03, 4.0), PI, false, "tomber", 10, Vector3(2.6, 0.7, 1.4), 70, 12]]:
		if F != "" and not c[0] in F.split(","): continue
		if not main.monde or main.monde.nom != c[1] or c[1] == "entrepot": await main.charge(c[1]); await pas(60)
		main.cam.set_process(false)
		var p: Perso = main.perso
		if not p.blessure.is_connected(blesse): p.blessure.connect(blesse)
		seed(5)
		p.revivre(c[2], c[3]); p.entree = Vector2(sin(c[3]), cos(c[3])); p.courir = c[4]
		if c[6] > 0: await pas(c[6])
		if c[5] == "tomber": p.tomber()
		elif c[5] == "trebucher": p.trebucher()
		if c[5] != "": p.entree = Vector2.ZERO
		print("== ", c[0])
		if F != "":
			var n: int = c[9]
			for i in n:
				if c[0] == "releve" and i == 4: p.se_relever(); print("releve ", p.etat, " ", p.rel_anim)
				var q := p.centre(); q.y = maxf(q.y, 0.4 if q.y < 2 else q.y)
				main.cam.cam.global_position = q + c[7]; main.cam.cam.look_at(q)
				await photo("%s_%d" % [c[0], i]); await pas(c[8])
		else:
			for i in 9:
				await pas(60); print("  t%.1f " % (i * 0.5 + 0.5), etat_txt(p), " pos ", p.centre().snapped(Vector3.ONE * 0.1))
			if not p.mort:
				var av := p.centre()
				p.se_relever(); print("  releve? ", p.etat, " ", p.rel_anim)
				var yy := []
				for i in 12: await pas(40); yy.append(snappedf(p.centre().y, 0.01))
				print("  hauteurs ", yy, " fin etat ", p.etat, " deplace ", av.distance_to(p.centre()), " au sol ", p.is_on_floor())
		print("  morceaux ", Objet.morceaux.size(), " taches ", main.monde.sang.taches.size())
	get_tree().quit()
func blesse(t: String) -> void: print("      >> ", t)
func menus() -> void:
	Reglages.qualite = 0; Reglages.applique()
	main.hud = Hud.new(); main.add_child(main.hud); main.hud.jeu = main
	main.hud.accueil(); await pas(4); await photo("m0")
	main.hud.reglages(main.hud.accueil); await pas(4); await photo("m1")
	await main.charge("entrepot"); await pas(40)
	await photo("m2")
	main.hud.tactile = true; main.hud.maj(); await pas(4); await photo("m3")
	Reglages.gore = 3
	var p: Perso = main.perso
	p.revivre(Vector3(5, 6.5, 1.5)); p.lance_corps(); p.etat = Perso.E.CHUTE
	p.membres["head"].linear_velocity.y = -5
	await pas(420)
	print(etat_txt(p), " ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	main.cam.set_process(false)
	var q := p.centre(); main.cam.cam.global_position = q + Vector3(1.2, 1.5, 1.7); main.cam.cam.look_at(q)
	await photo("m4")
	main.hud.pause(); await pas(4); await photo("m5")
	get_tree().quit()
