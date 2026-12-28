extends Node
## Bancs d'essai : godot --path game -- --test nom
var main: Node
var premiere := true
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
	for i in (9 if premiere else 3): await RenderingServer.frame_post_draw
	premiere = false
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
func gros_plans() -> void:
	Reglages.qualite = 0; Reglages.applique(); Reglages.secousses = false
	await main.charge("entrepot")
	main.cam.set_process(false)
	main.monde.soleil.rotation_degrees = Vector3(-50, 150, 0)
	var p: Perso = main.perso
	p.set_physics_process(false)
	p.revivre(Vector3(3.0, 0.02, 4), 0.0); p.set_physics_process(false)
	await pas(3)
	var h := p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["hand_l"]).origin
	main.cam.cam.fov = 40
	for v in [["h0", Vector3(0.75, 0.1, 0.5)], ["h1", Vector3(-0.2, 0.1, 0.9)], ["h2", Vector3(0.9, 0.2, -0.4)]]:
		main.cam.cam.global_position = h + v[1]; main.cam.cam.look_at(h + Vector3.DOWN * 0.08); await photo(v[0])
	main.cam.cam.fov = 50
	for a in [["marche", 1.71], ["course", 4.28]]:
		for i in 10:
			p.pose = p.lit(a[0], i / 10.0 * p.anims[a[0]].length); p.bassin = p.pose["*"]; p.applique_pose()
			var c := p.global_position + Vector3.UP * 0.95
			main.cam.cam.global_position = c + Vector3(2.6, 0.1, 0.0); main.cam.cam.look_at(c); await photo("%s_c%d" % [a[0], i])
			main.cam.cam.global_position = c + Vector3(0.4, 0.1, 2.6); main.cam.cam.look_at(c); await photo("%s_f%d" % [a[0], i])
	get_tree().quit()

func galerie() -> void:
	Reglages.qualite = 0; Reglages.applique(); Reglages.secousses = false
	await main.charge("entrepot")
	main.cam.set_process(false); main.monde.soleil.rotation_degrees = Vector3(-50, 150, 0)
	var p: Perso = main.perso
	p.revivre(Vector3(3.0, 0.02, 4), 0.0); p.set_physics_process(false); await pas(2)
	var L := []
	for q in OS.get_environment("L").split(","):
		var a := q.split(":")
		var t := float(a[1])
		p.pose = p.lit(a[0], t * p.anims[a[0]].length); p.bassin = p.pose["*"]; p.applique_pose()
		p.poing = {"_l": float(a[3]), "_r": float(a[3])}; p.maj_doigts(1.0)
		p.sk.force_update_all_bone_transforms()
		var c := p.global_position + Vector3.UP * 0.95
		var d: Vector3 = {"c": Vector3(2.4, 0.1, 0.5), "f": Vector3(0.7, 0.1, 2.4), "m": Vector3(0.5, 0.15, 0.5), "n": Vector3(-0.1, 0.05, 0.7), "o": Vector3(0.6, 0.1, -0.35)}[a[2]]
		main.cam.cam.fov = 52
		if a[2] in ["m", "n", "o"]: c = p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["middle_01_l"]).origin; main.cam.cam.fov = 34
		main.cam.cam.global_position = c + d; main.cam.cam.look_at(c)
		await photo("g%d" % L.size()); L.append(q)
	print("IMAGES ", L.size())
	get_tree().quit()
func cours_dedans() -> void:
	# il court droit dans quelque chose : il doit toujours finir par terre ; en marchant, jamais
	for c in [["mur", Vector3(-9, 0.03, -8.0), PI], ["poteau", Vector3(6.6, 0.03, -1.5), PI], ["chaise", Vector3(1.7, 0.03, 4.0), PI], ["fauteuil", Vector3(-6.5, 0.03, 4.0), PI], ["canape", Vector3(-4.2, 0.03, -5.0), 0.0],
			["baril", Vector3(12.0, 0.03, 3.6), 0.0], ["etagere", Vector3(-11.6, 0.03, -6.0), PI], ["cartons", Vector3(-9.3, 0.03, 3.5), 0.0], ["caisses", Vector3(7.5, 0.03, -2.0), 0.0], ["vitre", Vector3(5.38, 0.03, 0.9), 0.0], ["quai", Vector3(-9.0, 0.03, -5.5), -PI / 2]]:
		for vite in [true, false]:
			await main.charge("entrepot"); await pas(30)
			var p: Perso = main.perso
			p.revivre(c[1], c[2]); p.entree = Vector2(sin(c[2]), cos(c[2])); p.courir = vite
			var tombe := -1.0
			for i in 400:
				await get_tree().physics_frame
				if p.etat != Perso.E.DEBOUT: tombe = i / 120.0; break
			print("%-9s %s : %s" % [c[0], "COURT " if vite else "marche", ("tombe a %.1fs etat %d" % [tombe, p.etat]) if tombe >= 0 else "reste debout"])
	get_tree().quit()
func escaliers() -> void:
	await main.charge("entrepot")
	var p: Perso = main.perso
	var N := {}
	for sens in ["monte", "descend"]:
		for vite in [false, true]:
			var ch := 0
			for k in 6:
				p.revivre(Vector3(-2.5, 0.03, -5.5 + randf_range(-0.4, 0.4)) if sens == "monte" else Vector3(6.6, 3.25, -5.5 + randf_range(-0.4, 0.4)), PI / 2 if sens == "monte" else -PI / 2)
				p.entree = Vector2(1, randf_range(-0.12, 0.12)) if sens == "monte" else Vector2(-1, randf_range(-0.12, 0.12)); p.courir = vite
				for i in (900 if not vite else 400):
					await get_tree().physics_frame
					if p.etat != Perso.E.DEBOUT: ch += 1; break
					if sens == "monte" and p.global_position.x > 6.0 or sens == "descend" and p.global_position.x < -1.5: break
				if k == 0: print("   fin ", p.global_position.snapped(Vector3.ONE * 0.1))
			print(sens, " ", "court" if vite else "marche", " : ", ch, " chutes sur 6")
	get_tree().quit()
func traverse() -> void:
	Reglages.invincible = true
	# lache le corps partout autour de l'immeuble et compte les segments passes dans le decor
	await main.charge("immeuble")
	var p: Perso = main.perso
	var pires := {}
	var e: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var total := 0; var dedans := 0
	for k in 26:
		seed(k)
		var a := Vector3(randf_range(-11, 11), 33.03, randf_range(1, 5)); var c := 0.0
		if k % 3 == 1: a = Vector3(randf_range(-11, 11), 33.03, -4); c = PI
		if k % 3 == 2: a = Vector3([-7.5, 1.5].pick_random() + randf_range(-0.5, 0.5), 3.75 + 3.2 * [2, 4, 6].pick_random(), 8.1); c = randf() * TAU
		p.revivre(a, c); p.entree = Vector2(sin(c), cos(c)); p.courir = k % 2 == 0
		for i in 900:
			await get_tree().physics_frame
			if p.etat == Perso.E.DEBOUT: continue
			p.entree = Vector2.ZERO
			if i % 4: continue
			for n in p.membres:
				total += 1
				var q := PhysicsPointQueryParameters3D.new(); q.position = p.membres[n].global_position; q.collision_mask = 33
				var r: Array = e.intersect_point(q, 1)
				if r or q.position.y < -0.3:
					dedans += 1; pires[n] = pires.get(n, 0) + 1
		if p.peut_se_relever():
			p.se_relever(); await pas(520)
			var q2 := PhysicsPointQueryParameters3D.new(); q2.position = p.global_position + Vector3.UP * 1.0; q2.collision_mask = 33
			if k % 3 == 2 or not e.intersect_point(q2, 1).is_empty(): print("  releve en ", p.global_position.snapped(Vector3.ONE * 0.1), " etat ", p.etat, " dans un mur ", not e.intersect_point(q2, 1).is_empty())
	print("segments dans le decor : ", dedans, " sur ", total, " ", pires)
	get_tree().quit()
func cartes() -> void:
	for m in ["entrepot", "immeuble", "combat", "crash", "parachute", "piscine", "usine", "falaise", "nuit"]:
		await main.charge(m)
		await pas(260)
		var n := 0
		for o in main.monde.objets.get_children(): if o is Objet and not o.freeze and o.linear_velocity.length() > 0.2: n += 1
		print(m, " objets ", main.monde.objets.get_child_count(), " bougent ", n, " casses ", Objet.morceaux.size(), " perso ", main.perso.global_position.snapped(Vector3.ONE * 0.01), " etat ", main.perso.etat, " adversaire ", main.monde.adversaire != null)
	get_tree().quit()
func baston() -> void:
	Reglages.gore = 3
	await main.charge("combat")
	var p: Perso = main.perso
	main.adversaire(0); await pas(5)
	var q: Perso = main.monde.adversaire
	q.blessure.connect(func(t: String) -> void: print("        >> adversaire : ", t))
	for c in ["direct_g", "direct_d", "crochet", "uppercut", "pied_haut", "pied_bas"]:
		var ko := 0; var touche := 0; var vt := 0.0; var hm := 0.0; var rel := []
		for k in 5:
			seed(k * 7 + 3)
			p.revivre(Vector3(0, 1.03, -4.6), 0.0); q.revivre(Vector3(0, 1.03, -3.2 + randf_range(-0.2, 0.3)), PI)
			await pas(30)
			p.combat.frappe(c)
			var pv0 := q.pv
			for i in 150:
				await get_tree().physics_frame
				if q.etat == Perso.E.CHUTE: vt = maxf(vt, q.membres["head"].linear_velocity.length()); hm = maxf(hm, q.membres["pelvis"].global_position.y - 1.0)
			if q.pv < pv0: touche += 1
			if q.etat != Perso.E.DEBOUT:
				ko += 1
				for i in 900:
					await get_tree().physics_frame
					if q.etat == Perso.E.DEBOUT: rel.append(snappedf((i + 150) / 120.0, 0.1)); break
		print("%-10s touche %d/5 au tapis %d/5 vitesse tete %.1f debout apres %s" % [c, touche, ko, vt, rel])
	# prise et projection
	p.revivre(Vector3(0, 1.03, -4.6), 0.0); q.revivre(Vector3(0, 1.03, -3.7), PI); await pas(30)
	p.combat.attrape(); print("prise : ", p.combat.porte_perso != null); await pas(120)
	var d0: Vector3 = q.centre(); p.combat.attrape(); await pas(150); print("projete a ", snappedf(d0.distance_to(q.centre()), 0.1), " m, ecart ", q.membres["head"].global_position.distance_to(q.membres["spine_03"].global_position))
	# objet lance
	p.revivre(Vector3(-5.4, 0.03, 0.4), 0.0); await pas(20); p.cap = 0.0
	for o in main.monde.objets.get_children(): if o.type == "chaise": p.combat.prend_objet(o); break
	await pas(40); print("tient ", p.combat.porte_objet.type if p.combat.porte_objet else "rien")
	q.revivre(Vector3(-5.4, 0.03, 4.4), PI); await pas(10); p.combat.attrape(); await pas(240); print("chaise lancee sur lui : etat ", q.etat, " pv ", q.pv)
	get_tree().quit()
func tirs() -> void:
	Reglages.gore = 3
	await main.charge("combat")
	var p: Perso = main.perso
	main.adversaire(0); await pas(5)
	var q: Perso = main.monde.adversaire
	var a: Objet = main.monde.pose("pistolet", 0, -4, 1.2)
	p.combat.prend_objet(a)
	for z in ["thigh_l", "calf_r", "upperarm_r", "spine_02", "head"]:
		q.revivre(Vector3(0, 1.03, -0.9), PI); p.revivre(Vector3(0, 1.03, -5.2), 0.0)
		if not p.combat.porte_objet: a.global_position = p.global_position + Vector3.UP; p.combat.prend_objet(a)
		await pas(20)
		p.combat.vise_arme = true
		for i in 60: p.combat.point_vise = q.point(z); await get_tree().physics_frame
		p.combat.munitions = 9; p.combat.tire()
		print("tir ", z, " -> balles ", q.balles.keys(), " etat ", q.etat, " mort ", q.mort, " pv ", q.pv)
		var hd := []; var rouli := 0.0; var debout := -1.0
		for i in 2400:
			await get_tree().physics_frame
			if q.etat == Perso.E.CHUTE and i % 120 == 60 and hd.size() < 8:
				hd.append(snappedf(minf(q.membres["hand_l"].global_position.distance_to(q.membres[z].global_position), q.membres["hand_r"].global_position.distance_to(q.membres[z].global_position)), 0.01))
			if q.etat == Perso.E.DEBOUT and i > 5: debout = i / 120.0; break
		print("   main-blessure au sol ", hd, " debout apres ", debout, " s, boite ", q.jambe_cassee())
		if q.etat == Perso.E.DEBOUT:
			q.vivant_ia.mode = 9; q.set("entree", Vector2(0, 0.5)); 
			var x0 := q.global_position
			for i in 120: q.velocity.z = 0.6; q.vit = 0.6; await get_tree().physics_frame
			var md := 9.0
			for s in ["_l", "_r"]: md = minf(md, (q.sk.global_transform * q.sk.get_bone_global_pose(q.os_id["hand" + s])).origin.distance_to(q.point(z)))
			print("   debout : main a ", snappedf(md, 0.01), " m de la blessure")
			q.vivant_ia.mode = 0
	# objets
	for t in ["bouteille", "vase", "caisse", "tele", "baril"]:
		var o: Objet = main.monde.pose(t, 4.0, -8.0, 0.02); await pas(10)
		p.revivre(Vector3(0, 0.03, -9.5), 0.0); p.combat.prend_objet(a) if not p.combat.porte_objet else null; await pas(5)
		p.combat.vise_arme = true
		for i in 60: p.combat.point_vise = o.global_position; await get_tree().physics_frame
		p.combat.munitions = 9; p.combat.tire(); await pas(20)
		print("tir sur ", t, " : ", "casse" if not is_instance_valid(o) or o.casse else "intact, vitesse %.1f" % o.linear_velocity.length())
	get_tree().quit()
func saut() -> void:
	for cas in ["normal", "tard", "vrille", "rien"]:
		await main.charge("parachute")
		var p: Perso = main.perso
		p.blessure.connect(func(t: String) -> void: print("        >> ", t))
		p.entree = Vector2(0, 1); p.courir = true
		for i in 600:
			await get_tree().physics_frame
			if p.pilote: break
		p.entree = Vector2.ZERO
		print(cas, " saute : ", p.pilote != null, " y ", snappedf(p.centre().y, 1.0))
		var pa: Parachute = main.monde.para
		if not pa: continue
		var vmax := 0.0; var ouvert := false; var rl := 0.0
		for i in 120 * 110:
			await get_tree().physics_frame
			if pa.fini: break
			vmax = maxf(vmax, -pa.vz)
			if i == 900: var ch: Membre = p.membres["spine_03"]; print("   a 7,5 s : ventre vers le sol ", snappedf(-(ch.global_basis * p.rg("spine_03").basis.orthonormalized().inverse()).z.y, 0.01), " rotation ", snappedf(ch.angular_velocity.length(), 0.1))
			var seuil: float = {"normal": 350.0, "tard": 45.0, "vrille": 420.0, "rien": -1.0}[cas]
			if cas == "vrille" and pa.alt < seuil + 60 and pa.phase == "libre": pa.tourne = 1.0
			if pa.alt < seuil and not ouvert: ouvert = true; pa.ouvre(); print("   ouvre a ", snappedf(pa.alt, 1), " m, vitesse ", snappedf(-pa.vz, 0.1), " -> ", pa.phase)
			if pa.phase == "voile": pa.manche = Vector2(0, 1.0 if pa.alt < 9.0 else 0.0)
		print("   vmax ", snappedf(vmax, 0.1), " m/s, sol a ", snappedf(-pa.vz, 0.1), " m/s : ", pa.message)
		await pas(500); print("   ", etat_txt(p))
	get_tree().quit()
func engins() -> void:
	await main.charge("crash")
	var p: Perso = main.perso
	for m in main.monde.machines:
		p.revivre(Vector3(-6, 0.03, 4), 0.0); await pas(5)
		if m.genre == "trampoline": p.revivre(m.global_position + Vector3(0, 0.05, 0), 0.0)
		elif m.genre == "marteau": p.revivre(m.global_position + Vector3(0, 0.03, 0.4), 0.0)
		else: p.revivre(m.global_position + Vector3(0.6, 0.05, 1.2), 0.0); await pas(5); m.utilise(p)
		var h := 0.0; var x0 := p.global_position; var loin := 0.0; var vm := 0.0
		for i in 900:
			await get_tree().physics_frame
			h = maxf(h, p.centre().y); loin = maxf(loin, p.centre().distance_to(x0)); vm = maxf(vm, p.vitesse().length())
		print("%-11s hauteur %.1f distance %.1f vitesse %.1f etat %d" % [m.genre, h, loin, vm, p.etat], " morceaux ", Objet.morceaux.size())
	get_tree().quit()

func visuel() -> void:
	Reglages.qualite = 0; Reglages.applique(); Reglages.secousses = false; Reglages.gore = 3
	var L := OS.get_environment("L").split(",")
	var carte := ""
	for q in L:
		var a := q.split(":")   # scene : images : pas
		var sc := a[0]; var n := int(a[1]); var pp := int(a[2])
		var mp: String = {"parachute": "parachute", "voile": "parachute", "canon": "crash", "catapulte": "crash", "crash": "crash", "marche": "entrepot", "course": "entrepot", "boite": "entrepot", "bras": "entrepot"}.get(sc, "combat")
		if mp != carte: carte = mp; await main.charge(mp); await pas(10)
		var p: Perso = main.perso
		main.cam.set_process(false)
		var c := main.cam.cam as Camera3D
		var e: Perso = null
		if mp == "combat": main.adversaire(0); await pas(3); e = main.monde.adversaire; seed(4)
		var suivi := p; var dec := Vector3(2.6, 0.3, 0.6); var haut := 0.0
		match sc:
			"marche", "course":
				p.revivre(Vector3(-2, 0.03, 4.5), PI / 2); p.entree = Vector2(1, 0); p.courir = sc == "course"; await pas(100); dec = Vector3(0.5, 0.2, 2.7)
			"boite":
				p.revivre(Vector3(-2, 0.03, 4.5), PI / 2); await pas(10); p.balles["thigh_r"] = true; p.mal = "thigh_r"; p.entree = Vector2(1, 0); await pas(200); dec = Vector3(1.4, 0.2, 2.2)
			"bras":
				p.revivre(Vector3(-2, 0.03, 4.5), PI / 2); await pas(10); p.fracture("lowerarm_l", p.point("lowerarm_l")); p.fracture("calf_r", p.point("calf_r")); p.entree = Vector2(1, 0); await pas(200); dec = Vector3(1.2, 0.0, -1.6)
			"uppercut", "crochet", "pied_haut", "direct_d", "batte":
				p.revivre(Vector3(0, 1.03, -4.4), 0.0); e.revivre(Vector3(0, 1.03, -3.3), PI); await pas(40)
				if sc == "batte":
					var b: Objet = main.monde.pose("batte", 3, -8, 1.0); p.combat.prend_objet(b); await pas(30)
				p.combat.frappe(sc); dec = Vector3(2.9, 0.1, 0.7); await pas(14)
			"tir":
				p.revivre(Vector3(0, 1.03, -5.2), 0.0); e.revivre(Vector3(0, 1.03, -1.6), PI); var b: Objet = main.monde.pose("pistolet", 3, -8, 1.0); p.combat.prend_objet(b); p.combat.vise_arme = true
				for i in 60: p.combat.point_vise = e.point("thigh_l"); await get_tree().physics_frame
				dec = Vector3(-2.2, 0.35, -0.6)
			"balle":
				p.revivre(Vector3(0, 1.03, -5.4), 0.0); e.revivre(Vector3(0, 1.03, -3.0), PI); await pas(20); e.balle("thigh_l", e.point("thigh_l"), Vector3.BACK, p); suivi = e; dec = Vector3(1.8, 1.5, 0.9); await pas(20)
			"prise":
				p.revivre(Vector3(0, 1.03, -4.4), 0.0); e.revivre(Vector3(0, 1.03, -3.5), PI); await pas(30); p.combat.attrape(); await pas(70); dec = Vector3(3.0, 0.2, 0.8)
			"parachute", "voile":
				p.entree = Vector2(0, 1); p.courir = true
				for i in 600:
					await get_tree().physics_frame
					if p.pilote: break
				p.entree = Vector2.ZERO; await pas(500 if sc == "parachute" else 200)
				if sc == "voile": p.pilote.ouvre(); await pas(60); dec = Vector3(7, 1.0, 7); haut = 2.6
				else: dec = Vector3(1.7, 0.5, 1.7)
			"canon", "catapulte":
				var m: Machine = main.monde.machines[0 if sc == "canon" else 1]
				p.revivre(m.global_position + Vector3(0.6, 0.05, 1.2), 0.0); await pas(5); m.utilise(p); await pas(80); dec = Vector3(-4.0, 2.4, 6.5)
			"crash": p.revivre(Vector3(-6, 0.03, 4), 1.0); dec = Vector3(-14, 9, 17)
			"ring": dec = Vector3(-6.5, 2.8, -5.5); p.revivre(Vector3(0, 1.03, -4.6), 0.0); await pas(20)
		for i in n:
			var o := suivi.centre() + Vector3.UP * haut
			if sc in ["uppercut", "crochet", "pied_haut", "direct_d", "batte", "prise"]: o = (p.centre() + e.centre()) * 0.5
			c.global_position = o + dec; c.look_at(o)
			await photo("%s_%d" % [sc, i])
			if sc == "tir" and i == 0: p.combat.tire(); await pas(2)
			if sc == "prise" and i == 1: p.combat.attrape()
			await pas(pp)
	get_tree().quit()

func arme_main() -> void:
	Reglages.qualite = 0; Reglages.applique()
	await main.charge("combat"); main.adversaire(-1); main.cam.set_process(false)
	var p: Perso = main.perso
	p.revivre(Vector3(0, 1.03, -5.2), 0.0)
	var b: Objet = main.monde.pose("pistolet", 3, -8, 1.0); p.combat.prend_objet(b)
	for k in 3:
		p.combat.vise_arme = k != 0
		for i in 80: p.combat.point_vise = Vector3(0, 2.2 if k == 1 else 1.6, 3); await get_tree().physics_frame
		var h: Vector3 = p.combat.main_monde("_r").origin
		print("main ", h, " arme ", b.global_position, " visible ", b.is_visible_in_tree(), " leve ", p.combat.leve, " poing ", p.poing, " porte ", p.combat.porte_objet, " enfants ", b.get_child(0).mesh)
		main.cam.cam.fov = 40
		for v in [Vector3(-0.8, 0.2, 0.1), Vector3(0.6, 0.35, -0.6)]:
			main.cam.cam.global_position = h + v; main.cam.cam.look_at(h + Vector3(0, 0, 0.05)); await photo("a%d%d" % [k, 0 if v.x < 0 else 1])
	get_tree().quit()

func details() -> void:
	Reglages.qualite = 0; Reglages.applique(); Reglages.gore = 3; Reglages.secousses = false
	main.hud = Hud.new(); main.add_child(main.hud); main.hud.jeu = main
	main.hud.accueil(); await pas(4); await photo("d0")
	await main.charge("parachute"); main.hud.visible = false
	var p: Perso = main.perso
	p.entree = Vector2(0, 1); p.courir = true
	for i in 600:
		await get_tree().physics_frame
		if p.pilote: break
	p.entree = Vector2.ZERO; await pas(1100); main.cam.set_process(false)
	for k in 2:
		var o := p.centre(); main.cam.cam.global_position = o + Vector3(1.1, -0.25 + k * 0.7, 0.5); main.cam.cam.look_at(o); await photo("d%d" % (1 + k)); await pas(7)
	main.hud.visible = true; main.hud.maj(); await pas(3); main.cam.set_process(true); await pas(40); await photo("d3")
	await main.charge("combat"); main.adversaire(0); await pas(20)
	p = main.perso; var e: Perso = main.monde.adversaire
	p.revivre(Vector3(0, 1.03, -4.2), 0.0); main.cam.recale(); await pas(60); main.ralentir(true); await pas(200)
	main.hud.croix(true, "Tête"); await pas(4); await photo("d4"); main.ralentir(false)
	p.revivre(Vector3(2, 1.03, -4.6), PI); await pas(20); p.tomber(); await pas(20); p.fracture("calf_l", p.point("calf_l")); p.fracture("lowerarm_r", p.point("lowerarm_r")); await pas(500)
	print("os ", p.os_sortis.size(), " pli ", p.pli.keys()); main.cam.set_process(false); main.hud.visible = false
	var zz := ["calfb_l", "lowerarmb_r"]
	for k in 2:
		var o: Vector3 = p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id[zz[k]]).origin
		main.cam.cam.fov = 45; main.cam.cam.global_position = o + Vector3(0.45, 0.65, 0.45); main.cam.cam.look_at(o); await photo("d%d" % (5 + k))
	main.hud.visible = true; main.cam.set_process(true); main.hud.menu_objets(); await pas(5); await photo("d7")
	get_tree().quit()
func perf() -> void:
	for cas in [["combat", -1, "debout"], ["combat", 1, "combat"], ["combat", 0, "deux au sol"], ["entrepot", -1, "au sol"]]:
		await main.charge(cas[0])
		main.adversaire(cas[1]); await pas(60)
		var p: Perso = main.perso
		p.entree = Vector2(0.1, 0.4) if cas[2] == "debout" else Vector2.ZERO
		if cas[2].contains("sol"): p.tomber(); if main.monde.adversaire: main.monde.adversaire.tomber()
		await pas(20)
		var t0 := Time.get_ticks_usec(); var n := 360
		await pas(n)
		print("%-12s %.2f ms par pas (budget a 120 Hz : 8.3)" % [cas[2], (Time.get_ticks_usec() - t0) / 1000.0 / n])
	get_tree().quit()

func gore() -> void:
	Reglages.qualite = 1; Reglages.applique(); Reglages.gore = 3; Reglages.secousses = false
	await main.charge("parachute")
	var p: Perso = main.perso
	p.entree = Vector2(0, 1); p.courir = true
	for i in 600:
		await get_tree().physics_frame
		if p.pilote: break
	p.entree = Vector2.ZERO; await pas(1100); main.cam.set_process(false)
	for k in 2:
		var o := p.centre(); main.cam.cam.fov = 45; main.cam.cam.global_position = o + Vector3(1.2, -0.45 + k * 0.7, 0.7); main.cam.cam.look_at(o); await photo("k%d" % k); await pas(7)
	await main.charge("combat"); main.adversaire(-1); await pas(20); main.cam.set_process(false)
	p = main.perso
	p.revivre(Vector3(2, 1.03, -4.6), PI); await pas(20); p.tomber(); await pas(30); p.fracture("lowerarm_r", p.point("lowerarm_r")); await pas(500)
	print("os ", p.os_sortis.size(), " pli ", p.pli.keys())
	var a: Node3D = p.os_sortis[0]
	var o2 := a.global_position; var n: Vector3 = a.get_child(0).global_basis.y.normalized()
	main.cam.cam.fov = 40; main.cam.cam.global_position = o2 + (n + Vector3.UP * 0.9).normalized() * 0.55; main.cam.cam.look_at(o2); await photo("k2")
	main.cam.cam.global_position = o2 + Vector3(1.1, 1.1, 0.9); main.cam.cam.look_at(p.centre()); await photo("k3")
	p.revivre(Vector3(0, 1.03, -4.6), 0.0); await pas(20); p.balle("thigh_r", p.point("thigh_r") + Vector3(0, 0, 0.09), Vector3.FORWARD, p); await pas(1000)
	p.se_relever(); await pas(700); print(p.etat); main.cam.cam.global_position = p.centre() + p.avant() * 2.3 + Vector3(0.7, 0.1, 0); main.cam.cam.look_at(p.centre() - Vector3.UP * 0.25); await photo("k4")
	p.pv = 100; await pas(1); p.soigner(); p.pli.clear(); p.fracture("calf_l", p.point("calf_l")); p.fracture("upperarm_r", p.point("upperarm_r")); p.entree = Vector2(0, 0.0); await pas(120)
	main.cam.cam.global_position = p.centre() + p.avant() * 2.3 + Vector3(-0.9, 0.1, 0); main.cam.cam.look_at(p.centre() - Vector3.UP * 0.25); await photo("k5")
	get_tree().quit()
func suivi() -> void:
	await main.charge("combat")
	var p: Perso = main.perso
	main.adversaire(0); await pas(5)
	var q: Perso = main.monde.adversaire
	for ty in ["chaise", "bouteille", "tabouret", "batte"]:
		p.revivre(Vector3(-7.2, 0.03, 0.4), 0.0); await pas(20); p.cap = 0.0
		var o := Objet.cree(ty); main.monde.objets.add_child(o); o.global_position = Vector3(-7.2, 0.8, 1.2); p.combat.prend_objet(o)
		await pas(60)
		q.revivre(Vector3(-7.2, 0.03, 4.4), PI); await pas(10); p.combat.attrape()
		var mini := 9.0; var ou := Vector3.ZERO
		for i in 240:
			await get_tree().physics_frame
			if not is_instance_valid(o): break
			var d := o.global_position.distance_to(q.centre()); if d < mini: mini = d; ou = o.global_position - q.global_position
		print(ty, " cap ", snappedf(p.cap, 0.01), " etat ", q.etat, " pv ", q.pv, " au plus pres ", mini, " ", ou)
	await main.charge("entrepot"); p = main.perso
	for sens in ["monte", "descend"]:
		for k in 14:
			p.revivre(Vector3(-2.5, 0.03, -5.5 + randf_range(-0.4, 0.4)) if sens == "monte" else Vector3(6.6, 3.25, -5.5 + randf_range(-0.4, 0.4)), PI / 2 if sens == "monte" else -PI / 2)
			var dz := randf_range(-0.12, 0.12)
			p.entree = Vector2(1, dz) if sens == "monte" else Vector2(-1, dz); p.courir = true
			for i in 400:
				await get_tree().physics_frame
				if p.etat != Perso.E.DEBOUT:
					print(sens, " chute etat ", p.etat, " a ", p.global_position.snapped(Vector3.ONE * 0.01), " dz ", snappedf(dz, 0.01), " t_air ", p.t_air, " cause ", p.get_meta("cause", "?")); break
				if sens == "monte" and p.global_position.x > 6.0 or sens == "descend" and p.global_position.x < -1.5: break
	get_tree().quit()
func rayon() -> void:
	await main.charge("combat"); await pas(30)
	var e := get_world_3d_().direct_space_state
	for y in [0.8, 1.2, 1.5, 1.6, 1.8]:
		for x in [-5.8, -5.55, -5.4, -5.0]:
			var a := Vector3(x, y, 1.2)
			var ex := []
			for k in 3:
				var qr := PhysicsRayQueryParameters3D.create(a, Vector3(x, y, 6.0), 47); qr.exclude = ex
				var r := e.intersect_ray(qr)
				if r.is_empty(): break
				var c: Node3D = r.collider
				print(y, " ", x, " -> ", c.name, " ", c.get_class(), " type ", c.get("type"), " a ", r.position.snapped(Vector3.ONE * 0.01), " parent ", c.get_parent().name); ex.append(r.rid)
	get_tree().quit()
func get_world_3d_() -> World3D: return main.perso.get_world_3d()

func duels() -> void:
	# releve du joueur, sans mal puis blesse
	await main.charge("entrepot"); var p: Perso = main.perso
	for cas in ["indemne", "indemne", "indemne", "jambe cassee", "balle"]:
		p.revivre(Vector3(0, 0.03, 0), 0.0); await pas(30); Reglages.invincible = cas == "indemne"
		p.tomber()
		if cas == "jambe cassee": p.fracture("calf_l", p.point("calf_l"))
		if cas == "balle": p.balle("thigh_r", p.point("thigh_r") + Vector3(0, 0, 0.09), Vector3.FORWARD, p)
		await pas(240); var att := 0
		while not p.peut_se_relever() and att < 1500: await get_tree().physics_frame; att += 1
		p.se_relever(); var n := 0
		while p.etat != Perso.E.DEBOUT and n < 2400: await get_tree().physics_frame; n += 1
		print("%-13s se releve en %.2f s (attente %.1f s) gravite %.2f" % [cas, n / 120.0, att / 120.0, p.gravite()])
	Reglages.invincible = false
	for mode in [1, 2]:
		seed(5)
		await main.charge("combat"); main.adversaire(mode); await pas(5); p = main.perso; var q: Perso = main.monde.adversaire
		var chutes_j := 0; var chutes_a := 0; var pj := 0; var pa := 0; var morts := 0; var dehors := 0; var prec := false; var blocs := 0; var fige_t := 0
		for i in 120 * 75:
			await get_tree().physics_frame
			var c := q.centre() - p.centre(); c.y = 0
			p.entree = Vector2(c.x, c.z).normalized() * (0.6 if c.length() > 1.3 else 0.0)
			if i % 70 == 0 and p.etat == Perso.E.DEBOUT and c.length() < 1.7: p.combat.frappe(["direct_g", "crochet", "uppercut", "pied_haut"].pick_random())
			if p.peut_se_relever(): p.se_relever()
			if p.etat != pj and p.etat == Perso.E.CHUTE: chutes_j += 1
			if q.etat != pa and q.etat == Perso.E.CHUTE: chutes_a += 1
			pj = p.etat; pa = q.etat
			if p.mort and not prec: morts += 1; print("   joueur mort a ", i / 120, " s, balles ", p.balles, " casses ", p.casses.size())
			prec = p.mort
			if p.mort and i % 240 == 0: p.revivre(Vector3(0, 1.03, -4.6), 0.0)
			for w: Perso in [p, q]:
				if w.centre().y < -0.5 or w.centre().length() > 60: dehors += 1
		print("mode ", mode, " : 75 s, joueur au tapis ", chutes_j, " fois, adversaire ", chutes_a, " fois, joueur mort ", morts, ", sortis du decor ", dehors, ", etats ", p.etat, q.etat, " tirs recus ", p.balles)
	get_tree().quit()
func balcons() -> void:
	Reglages.invincible = true
	await main.charge("immeuble"); var p: Perso = main.perso; var e := p.get_world_3d().direct_space_state
	var ok := 0; var mur := 0; var hors := 0; var non := 0; var chute := 0
	for k in 40:
		seed(k)
		var y0: float = 3.75 + 3.2 * [2, 4, 6].pick_random() if k % 2 else 33.03
		var a := Vector3([-7.5, 1.5].pick_random() + randf_range(-0.6, 0.6), y0, 8.1) if k % 2 else Vector3(randf_range(-10, 10), y0, [6.6, -6.6].pick_random())
		p.revivre(a, randf() * TAU); await pas(20); p.tomber()
		for i in 1200:
			await get_tree().physics_frame
			if i > 200 and p.peut_se_relever(): break
		if not p.peut_se_relever(): non += 1; continue
		if p.centre().y < y0 - 1.0: chute += 1
		p.se_relever(); await pas(500)
		var q := PhysicsPointQueryParameters3D.new(); q.position = p.global_position + Vector3.UP * 1.1; q.collision_mask = 33
		if not e.intersect_point(q, 1).is_empty(): mur += 1; print("  DANS UN MUR ", p.global_position)
		elif p.etat != Perso.E.DEBOUT: hors += 1; print("  etat ", p.etat, " ", p.global_position, " depart ", a)
		else: ok += 1
	print("releves au bord et sur les balcons : ", ok, " bien debout, ", mur, " dans un mur, ", hors, " retombes, ", non, " pas relevables, dont ", chute, " apres avoir passe la rambarde")
	get_tree().quit()
func ecrans() -> void:
	Reglages.qualite = 1; Reglages.applique(); Reglages.secousses = false
	await main.charge("parachute"); var p: Perso = main.perso
	p.entree = Vector2(0, 1); p.courir = true
	for i in 600:
		await get_tree().physics_frame
		if p.pilote: break
	p.entree = Vector2.ZERO; await pas(1000); main.cam.set_process(false)
	var c: Camera3D = main.cam.cam; c.fov = 50
	c.get_parent().set_physics_process(false)
	for k in 2:
		await get_tree().process_frame
		var o := p.point("spine_02"); c.global_position = o + [Vector3(1.0, 0.75, 0.7), Vector3(-1.1, -0.35, 0.9)][k]; c.look_at(o)
		get_tree().paused = true; await photo("e%d" % k); get_tree().paused = false; await pas(9)
	await main.charge("combat"); main.adversaire(1); Reglages.mobile = true
	main.hud = Hud.new(); main.add_child(main.hud); main.hud.jeu = main; main.hud.tactile = true
	main.hud.maj(); await pas(30); await photo("e2")
	p = main.perso; p.tomber(); await pas(200); main.hud.maj(); await photo("e3")
	get_tree().quit()
func doigts_ecran() -> void:
	Reglages.qualite = 0; Reglages.applique(); Reglages.secousses = false
	main.hud = Hud.new(); main.add_child(main.hud); main.hud.jeu = main
	await main.charge("combat"); main.adversaire(1); main.hud.tactile = true
	main.hud.maj(); await pas(30); await photo("g0")
	var p: Perso = main.perso; p.tomber(); p.fracture("calf_l", p.point("calf_l")); await pas(260); main.hud.maj(); await photo("g1")
	p.revivre(Vector3(0, 1.03, -4.6), 0.0); var o := Objet.cree("pistolet"); main.monde.objets.add_child(o); p.combat.prend_objet(o); main.hud.vise = true; await pas(50); main.hud.maj(); await photo("g2")
	main.hud.vise = false; p.combat.lache(); main.hud.pause(); for i in 6: await get_tree().process_frame
	await photo("g3")
	get_tree().quit()
func visage() -> void:
	Reglages.qualite = 2; Reglages.applique(); Reglages.secousses = false
	await main.charge("combat"); main.adversaire(-1); main.cam.set_process(false)
	var p: Perso = main.perso; p.revivre(Vector3(0, 1.03, -4.2), PI * 0.62); await pas(30)
	p.set_physics_process(false)
	var c: Camera3D = main.cam.cam; c.fov = 22
	var v: Visage = p.visage
	for k in 6:
		p.set_process(false)
		for n in v.f.keys(): v.forme(n, 0.0)
		match k:
			1: v.forme("machoire", 1.0); v.forme("machoire_g", 0.8); v.forme("grimace", 0.6); v.forme("ferme", 0.75)
			2: v.forme("ferme", 1.0)
			3: v.forme("machoire", 0.7); v.forme("ecarquille", 1.0)
			4: v.forme("grimace", 1.0); v.forme("machoire", 0.2); v.forme("regard_g", 1.0)
			5: v.forme("ferme", 0.5); v.forme("machoire", 0.35); v.forme("regard_h", 1.0)
		var o := v.tete() * Vector3(0, 0.075, 0.03)
		c.global_position = o + p.avant() * 0.95 + Vector3.UP.cross(p.avant()) * (0.35 if k < 3 else -0.5) + Vector3.UP * 0.03; c.look_at(o); await photo("v%d" % k)
	get_tree().quit()

func trois() -> void:
	Reglages.qualite = 2; Reglages.applique(); Reglages.secousses = false
	await main.charge("combat"); main.adversaire(-1); main.cam.set_process(false)
	var c: Camera3D = main.cam.cam; c.fov = 24
	var k := 0
	for q in ["perso", "ouvrier", "sportive"]:
		var p := Perso.new(); p.qui = q; p.joueur = false; main.monde.add_child(p); p.revivre(Vector3(0.9 * k - 0.9, 1.03, -2.2), PI * 0.8); await pas(20)
		p.visage.cible = p.global_position + Vector3(0.5, 1.6, -3); await pas(20)
		var o := p.visage.tete() * Vector3(0, 0.075, 0.03)
		c.global_position = o + p.avant() * 1.0 + Vector3.UP.cross(p.avant()) * 0.3; c.look_at(o); await photo("t%d" % k); k += 1
	c.fov = 34; c.global_position = Vector3(0, 2.0, -7.2); c.look_at(Vector3(0, 1.95, -2.2)); await photo("t3")
	get_tree().quit()
func hauteurs() -> void:
	await main.charge("crash"); var p: Perso = main.perso; Reglages.gore = 3
	for h in [0.0, 1.0, 2.0, 3.0, 5.0, 8.0, 12.0, 20.0]:
		var l := []; var morts := 0
		for k in 10:
			p.revivre(Vector3(-30 + k * 0.7, 0.03 + h, 40), k * 0.6); await pas(2 if h > 0 else 20)
			p.tomber(); await pas(320 + int(h * 14)); l.append(p.casses.size()); morts += int(p.mort)
		print("%4.0f m : fractures %s  moyenne %.1f  morts %d/10" % [h, l, l.reduce(func(a, b): return a + b) / 10.0, morts])
	get_tree().quit()
func planche(nom: String, c: Vector3, o: Vector3, fov := 40.0) -> void:
	main.cam.cam.fov = fov; main.cam.cam.global_position = c; main.cam.cam.look_at(o); await photo(nom)
func releves() -> void:
	Reglages.qualite = 1; Reglages.applique(); Reglages.secousses = false
	await main.charge("combat"); main.adversaire(-1); main.cam.set_process(false)
	var p: Perso = main.perso; p.set_physics_process(false); p.set_process(false); p.revivre(Vector3(0, 1.03, -2), 0.0)
	var L := []
	for n in p.anims: if n.begins_with("rel_"): L.append(n)
	L.sort(); print(L)
	for n in L:
		for k in 6:
			p.modele.transform = Transform3D(Basis(), Vector3.ZERO)
			p.pose = p.lit(n, k / 5.0 * p.anims[n].length); p.bassin = p.pose["*"]; p.etat = Perso.E.RELEVE; p.applique_pose()
			var c := p.global_position + Vector3.UP * 0.7
			await planche("r_%s_%d" % [n, k], c + Vector3(3.2, 0.5, 1.6), c, 34)
	get_tree().quit()
func mains() -> void:
	Reglages.qualite = 1; Reglages.applique(); Reglages.secousses = false; Reglages.invincible = true
	await main.charge("combat"); main.adversaire(-1); main.cam.set_process(false)
	var p: Perso = main.perso
	seed(3); p.revivre(Vector3(1, 1.03, -3.4), 0.0); await pas(20); p.tomber(); await pas(420)
	for s in ["_l", "_r"]:
		var h: Vector3 = p.membres["hand" + s].global_position
		await planche("m0" + s, h + Vector3(0.45, 0.32, 0.3), h, 40)
	Reglages.invincible = false
	p.revivre(Vector3(0, 1.03, -3.4), PI); await pas(20); p.fracture("lowerarm_l", p.point("lowerarm_l")); p.douleur = 0.0; await pas(150)
	var c := p.centre(); await planche("m1", c + p.avant() * 2.4 + Vector3(0.7, 0.25, 0), c, 40)
	p.tomber(); p.douleur = 8.0; await pas(330); print("prises ", p.prises.keys(), " mal ", p.mal)
	c = p.centre(); await planche("m2", c + Vector3(1.3, 1.5, 1.0), c, 42)
	p.revivre(Vector3(0, 1.03, -3.4), PI); await pas(20); p.balle("thigh_r", p.point("thigh_r"), Vector3.BACK, p); await pas(330); print("prises ", p.prises.keys(), " mal ", p.mal)
	c = p.point("thigh_r"); await planche("m3", c + Vector3(0.9, 1.1, 0.8), c, 42)
	p.douleur = 0.0; await pas(60); p.se_relever(); await pas(1300); c = p.point("thigh_r"); await planche("m4", c + p.avant() * 1.3 + Vector3(0.5, 0.3, 0), c, 40)
	print("doigts poses : ", p.touche_doigts)
	get_tree().quit()
func film_cine() -> void:
	Reglages.qualite = 1; Reglages.applique(); Reglages.secousses = false; Reglages.gore = 2; Reglages.cinema = 2
	await main.charge("combat"); main.adversaire(0); await pas(5)
	var p: Perso = main.perso; var q: Perso = main.monde.adversaire
	var ty := OS.get_environment("COUP") if OS.get_environment("COUP") != "" else "uppercut"
	p.revivre(Vector3(0, 1.03, -4.4), 0.0); q.revivre(Vector3(0, 1.03, -3.3), PI); await pas(40)
	p.combat.frappe(ty)
	var i := 0; var dernier := ""
	for k in 1500:
		await get_tree().process_frame
		var c: Cinema = main.cine
		var clef := "%s%d" % [c.plan, int(c.t / (0.3 if c.plan == "impact" else 0.6))]
		if c.actif and clef != dernier and i < 15:
			dernier = clef
			await photo("c%d" % i); print(i, " ", c.plan, " t ", snappedf(c.t, 0.01), " ech ", snappedf(Engine.time_scale, 0.01), " ouv ", snappedf(q.visage.ouv, 0.01), " enf ", snappedf(q.visage.enf, 0.001), " etat ", q.etat); i += 1
		if not c.actif and i > 2: break
	print("images ", i, " touche ", q.pv < 100.0, " etat ", q.etat)
	get_tree().quit()

func pistolet() -> void:
	Reglages.qualite = 1; Reglages.applique(); Reglages.secousses = false; Reglages.cinema = 1
	await main.charge("combat"); main.adversaire(0); await pas(5)
	var p: Perso = main.perso; var q: Perso = main.monde.adversaire
	p.revivre(Vector3(0, 1.03, -4.6), 0.0); q.revivre(Vector3(0.0, 1.03, 0.6), PI); await pas(10)
	var o := Objet.cree("pistolet"); main.monde.objets.add_child(o); p.combat.prend_objet(o); main.cam.recale(); await pas(60)
	await photo("p0")
	var vise := func(n: int) -> void:
		for i in n:
			p.combat.vise_arme = true; p.combat.point_vise = main.viseur().pt; await get_tree().physics_frame
	main.cam.lacet = PI; main.cam.tang = -0.05
	await vise.call(80); await photo("p1")
	var c: Camera3D = main.cam.cam; main.cam.set_process(false)
	var G: Vector3 = p.combat.arme_t.origin
	for k in 3:
		c.fov = 40; c.global_position = G + [Vector3(0.75, 0.12, 0.35), Vector3(-0.7, 0.1, 0.45), Vector3(0.1, 0.35, -0.75)][k]; c.look_at(G - Vector3.UP * 0.03); await photo("p%d" % (2 + k))
	main.cam.set_process(true); await vise.call(20)
	var v: Dictionary = main.viseur(); print("vise : ", v.zone, " a ", v.pt)
	Reglages.cinema = 0; p.combat.tire(); await vise.call(3); await photo("p5"); await vise.call(60)
	print("touche ", q.balles, " etat ", q.etat)
	if OS.get_environment("VITE") != "": get_tree().quit(); return
	# precision : la balle va-t-elle ou la croix est posee ?
	for z in ["head", "spine_03", "thigh_l", "calf_r", "upperarm_r"]:
		q.revivre(Vector3(0.0, 1.03, 0.6), PI); await vise.call(60)
		var d: Vector3 = q.point(z) - c.global_position
		for i in 12:
			d = q.point(z) - c.global_position; main.cam.lacet = atan2(-d.x, -d.z); main.cam.tang = asin(d.normalized().y); await vise.call(6)
		p.combat.t_tir = 0.0; p.combat.munitions = 9; p.combat.tire(); await vise.call(5); print("croix sur ", z, " -> balle ", q.balles.keys())
	# camera de balle
	Reglages.cinema = 2; main.cine.repos_c = 0.0; q.revivre(Vector3(0.0, 1.03, 0.6), PI); await vise.call(60)
	for i in 12:
		var d: Vector3 = q.point("head") - c.global_position; main.cam.lacet = atan2(-d.x, -d.z); main.cam.tang = asin(d.normalized().y); await vise.call(6)
	p.combat.t_tir = 0.0; p.combat.tire(); var n := 0; var der := ""
	for k in 900:
		await get_tree().process_frame
		var clef := "%s%d" % [main.cine.plan, int(main.cine.t / 0.34)]
		if main.cine.actif and clef != der and n < 9: der = clef; await photo("b%d" % n); n += 1
		if not main.cine.actif and n > 2: break
	get_tree().quit()

func sonde_sol() -> void:
	await main.charge(OS.get_environment("CARTE")); await pas(5)
	var e: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for z in range(-24, 25, 2):
		var l := ""
		for x in range(-12, 13, 2):
			var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 11.0, z), Vector3(x, -9, z), 1))
			l += "%6s" % ("%.1f" % r.position.y if r else "..")
		print("z %3d %s" % [z, l])
	get_tree().quit()
func vue_carte() -> void:
	# CARTE, VUES="x,y,z>x,y,z;..."
	Reglages.qualite = int(OS.get_environment("Q")) if OS.get_environment("Q") != "" else 2; Reglages.applique(); Reglages.secousses = false
	await main.charge(OS.get_environment("CARTE")); await pas(40); main.cam.set_process(false)
	main.cam.cam.fov = 65; var i := 0
	for v in OS.get_environment("VUES").split(";"):
		var a := v.split(">")
		if a.size() < 2: main.cam.recale(); main.cam._process(0.02)
		else:
			var p := a[0].split_floats(","); var o := a[1].split_floats(",")
			main.cam.cam.global_position = Vector3(p[0], p[1], p[2]); main.cam.cam.look_at(Vector3(o[0], o[1], o[2]))
		await get_tree().process_frame; await photo("w%d" % i); i += 1
	get_tree().quit()

func plongeon() -> void:
	Reglages.cinema = 0; Reglages.secousses = false; Reglages.qualite = 1; Reglages.applique()
	await main.charge("piscine"); var p: Perso = main.perso; var rendu: bool = OS.get_environment("RENDU") != ""
	main.cam.set_process(not rendu)
	p.blessure.connect(func(t: String) -> void: print("      >> ", t))
	for cas in [["bord", Vector3(-3, 0.35, -16.3), 0.35], ["4 m", Vector3(1.0, 4.3, -19.6), 4.2], ["7,7 m", Vector3(-5, 7.8, -20), 7.7]]:
		p.revivre(cas[1], 0.0); await pas(20); p.entree = Vector2(0, 1); p.courir = true
		var i := 0; var vm := 0.0; var mini := 9.0; var n := 0
		while i < 900:
			await get_tree().physics_frame; i += 1
			if p.etat == Perso.E.DEBOUT and p.global_position.z > (-17.9 if cas[0] != "bord" else -16.0) and p.is_on_floor(): p.sauter()
			vm = maxf(vm, -p.vitesse().y); mini = minf(mini, p.centre().y)
			if p.etat == Perso.E.CHUTE: p.entree = Vector2.ZERO
			if rendu and cas[0] == "4 m" and p.etat == Perso.E.CHUTE and i % 20 == 0 and n < 6:
				var c := p.centre(); c.y = maxf(c.y, 0.0); main.cam.cam.global_position = c + Vector3(3.6, 0.9, 1.6); main.cam.cam.look_at(c); await photo("n%d" % n); n += 1
		print(cas[0], " : vitesse max ", snappedf(vm, 0.1), " fond atteint ", snappedf(mini, 0.1), " | apres : centre ", p.centre().snapped(Vector3.ONE * 0.1), " tete ", snappedf(p.membres["head"].global_position.y, 0.01), " immerge ", snappedf(p.immerge, 0.01), " pv ", snappedf(p.pv, 1), " casses ", p.casses.keys(), " mort ", p.mort)
	# nage
	p.revivre(Vector3(0, -0.6, 0), 0.0); await pas(200)
	var c0 := p.centre(); p.entree = Vector2(-1, 0); p.courir = false
	for k in 4:
		await pas(110)
		if rendu: var c := p.centre(); main.cam.cam.global_position = c + Vector3(-0.8, 0.9, 2.6); main.cam.cam.look_at(c); await photo("n%d" % (6 + k))
	print("nage : ", snappedf(p.centre().distance_to(c0) / (440 / 120.0), 0.01), " m/s tete ", snappedf(p.membres["head"].global_position.y, 0.01))
	var att := 0
	while p.sortie == Vector3.INF and att < 1600: await get_tree().physics_frame; att += 1
	print("bord trouve apres ", att / 120.0, " s : ", p.sortie, " relevable ", p.peut_se_relever())
	p.entree = Vector2.ZERO; p.se_relever()
	for k in 2:
		await pas(90)
		if rendu: var c := p.centre(); main.cam.cam.global_position = c + Vector3(2.2, 0.9, 2.2); main.cam.cam.look_at(c); await photo("n%d" % (10 + k))
	await pas(300); print("dehors : etat ", p.etat, " ", p.global_position, " mouille ", p.mouille)
	for t in ["bouteille", "canard", "caisse", "baril", "chaise_plastique", "masse"]: main.monde.pose(t, 0, 0, 2.0).sleeping = false
	await pas(1100); for o in main.monde.objets.get_children(): print("   ", o.type, " y ", snappedf(o.global_position.y, 0.01))
	get_tree().quit()

func lieux3() -> void:
	Reglages.cinema = 0; Reglages.secousses = false
	var ev := []
	await main.charge("falaise"); var p: Perso = main.perso; main.cam.set_process(false)
	p.blessure.connect(func(t: String) -> void: ev.append("%s @%s i%.2f v%.1f" % [t, p.centre().snapped(Vector3.ONE * 0.1), p.immerge, p.v_max]))
	for k in 3:
		ev.clear(); p.revivre(Vector3([-14.0, 3.6, 3.6][k], 12.6, -9.0), 0.0); await pas(30)
		p.entree = Vector2(0, 1); p.courir = k > 0; var i := 0; var vm := 0.0; var y0 := p.global_position.y
		while i < 1500 and p.immerge < 0.4:
			await get_tree().physics_frame; i += 1; vm = maxf(vm, -p.vitesse().y)
			if p.etat == Perso.E.DEBOUT and p.global_position.z > [3.4, 4.7, 99.0][k] and p.is_on_floor(): p.sauter()
		var zp := p.centre(); var pv := p.pv
		await pas(700)
		print("falaise ", k, " t ", i, " entree ", zp.snapped(Vector3.ONE * 0.1), " v ", snappedf(vm, 0.1), " pv ", int(pv), " puis ", p.centre().snapped(Vector3.ONE * 0.1), " etat ", p.etat, " immerge ", snappedf(p.immerge, 0.01), " ", ev)
	p.entree = Vector2.ZERO
	await main.charge("nuit"); p = main.perso; main.cam.set_process(false)
	p.blessure.connect(func(t: String) -> void: ev.append(t))
	for k in 2:
		ev.clear(); p.revivre(Vector3(0, 0.1, [2.2, -2.2][k]), 0.0); var i := 0; var vm := 0.0
		while i < 3000 and p.etat == Perso.E.DEBOUT: await get_tree().physics_frame; i += 1
		for j in 400: await get_tree().physics_frame; vm = maxf(vm, p.vitesse().length())
		print("nuit ", k, " percute apres ", snappedf(i / 120.0, 0.1), " s, v ", snappedf(vm, 0.1), " pv ", int(p.pv), " ", p.centre().snapped(Vector3.ONE * 0.1), " ", ev)
	p.revivre(Vector3(17.0, 0.3, 6.4), PI * 0.5); p.entree = Vector2.ZERO; await pas(30)
	await main.charge("usine"); p = main.perso; main.cam.set_process(false)
	p.revivre(Vector3(-0.8, 0.1, -4.9), -PI * 0.5); await pas(20); p.entree = Vector2(-1, 0); await pas(1100); print("usine escalier -> ", p.global_position.snapped(Vector3.ONE * 0.1), " etat ", p.etat); p.entree = Vector2.ZERO
	await main.charge("crash"); p = main.perso; main.cam.set_process(false)
	for m in main.monde.get_children(): if m is Machine and m.genre in ["catapulte", "voiture", "canon"]:
		p.revivre(m.global_position + Vector3(0, 0.1, 3.0), 0.0); await pas(20); m.utilise(p); var h := 0.0; var vm := 0.0
		for j in 900: await get_tree().physics_frame; h = maxf(h, p.centre().y); vm = maxf(vm, p.vitesse().length())
		print("machine ", m.genre, " hauteur ", snappedf(h, 0.1), " v ", snappedf(vm, 0.1), " finit ", p.centre().snapped(Vector3.ONE * 0.1), " pv ", int(p.pv))
	get_tree().quit()

func relief() -> void:
	await main.charge(OS.get_environment("CARTE")); await pas(5)
	var w: PhysicsDirectSpaceState3D = main.monde.get_world_3d().direct_space_state
	for x in [-14.0, -9.0, -6.0, -3.0, 0.0, 2.0, 4.0, 6.0, 10.0]:
		var l := []
		for i in 26:
			var z := -5.0 + i * 1.0; var r := w.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 11.4 if z > -3 else 20.0, z), Vector3(x, -8, z), 1)); l.append("%.1f %s" % [r.position.y, r.collider.get_index()] if r else "--")
		print("x ", x, " z -5.. ", l)
	get_tree().quit()

func mur() -> void:
	await main.charge("usine"); await pas(5)
	var w: PhysicsDirectSpaceState3D = main.monde.get_world_3d().direct_space_state
	for z in [-5.6, -5.3, -4.9, -4.5, -4.2]: for y in [0.3, 1.0]:
		var r := w.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(2, y, z), Vector3(-9, y, z), 1 | 32))
		if r: print(z, " ", y, " x ", snappedf(r.position.x, 0.01), " ", r.collider.get_parent().name, " ", r.collider.name, " ", r.collider.get_meta("matiere", ""))
	get_tree().quit()

func piste() -> void:
	await main.charge("falaise"); var p: Perso = main.perso; main.cam.set_process(false)
	p.revivre(Vector3(2.5, 12.6, -9.0), 0.0); await pas(30); p.entree = Vector2(0, 1)
	for i in 40:
		await pas(30); print(p.global_position.snapped(Vector3.ONE * 0.01), " ", p.etat, " sol ", p.is_on_floor(), " ", p.raison if "raison" in p else "")
		if p.etat == Perso.E.CHUTE: break
	get_tree().quit()

func portees() -> void:
	Reglages.cinema = 0; await main.charge("combat"); var p: Perso = main.perso; main.adversaire(0); await pas(5); var q: Perso = main.monde.adversaire
	for c in ["crochet", "uppercut", "pied_haut", "pied_bas"]:
		for d in [0.75, 1.0, 1.3, 1.6]:
			seed(5); p.revivre(Vector3(0, 1.03, -4.6), 0.0); q.revivre(Vector3(0, 1.03, -4.6 + d), PI); await pas(30)
			var pv := q.pv; p.combat.frappe(c); var best := 9.0; var bt := 0.0; var o := Vector3.ZERO; var z := ""; var dd := 0.0; var bm := Vector3.ZERO
			for i in 200:
				await get_tree().physics_frame
				if p.combat.coup == "": break
				var b := p.combat.bout_membre()
				for n in ["head", "spine_03", "spine_02", "calf_l", "calf_r", "thigh_l", "thigh_r"]:
					var e := b.distance_to(q.point(n)); if e < best: best = e; bt = p.combat.t; z = n; dd = p.global_position.distance_to(q.global_position); bm = p.to_local(b)
			print("%-10s d %.2f  mini %.2f vers %-8s a t %.2f (contact %.2f) corps %.2f pied/poing %s touche %s" % [c, d, best, z, bt, p.combat.infos(c).contact, dd, bm.snapped(Vector3.ONE * 0.01), q.pv < pv])
	get_tree().quit()

func pied() -> void:
	Reglages.cinema = 0; await main.charge("combat"); var p: Perso = main.perso; main.adversaire(0); await pas(5); var q: Perso = main.monde.adversaire
	p.revivre(Vector3(0, 1.03, -4.6), 0.0); q.revivre(Vector3(0, 1.03, -3.6), PI); await pas(30); p.combat.frappe("pied_haut")
	for i in 110:
		await get_tree().physics_frame
		if i % 6 == 0: print(snappedf(p.combat.t, 0.01), " pied ", p.to_local(p.combat.bout_membre()).snapped(Vector3.ONE*0.01), " hanche ", p.to_local(p.point("thigh_r")).snapped(Vector3.ONE*0.01), " but ", p.to_local(p.combat.point_impact(q)).snapped(Vector3.ONE*0.01), " etat ", q.etat, " rate ", p.combat.rate)
	get_tree().quit()

func jets() -> void:
	Reglages.cinema = 0; await main.charge("combat"); var p: Perso = main.perso; main.adversaire(0); await pas(5); var q: Perso = main.monde.adversaire
	for t in ["chaise", "bouteille", "caisse_plastique", "extincteur"]:
		for d in [2.0, 3.0]:
			p.revivre(Vector3(0, 1.03, -5.0), 0.0); q.revivre(Vector3(0, 1.03, -5.0 + d), PI); await pas(20)
			var a: Objet = main.monde.pose(t, 0, -4, 1.3); p.combat.prend_objet(a); await pas(40); p.combat.frappe("lancer"); var m := 9.0; var v := 0.0; var h := Vector3.ZERO
			for i in 240:
				await get_tree().physics_frame
				if not is_instance_valid(a): break
				if p.combat.porte_objet == null:
					var e := a.global_position.distance_to(q.centre()); if e < m: m = e; v = a.linear_velocity.length(); h = a.global_position
			print(t, " d ", d, " passe a ", snappedf(m, 0.01), " v ", snappedf(v, 0.1), " en ", h.snapped(Vector3.ONE * 0.1), " etat ", q.etat, " pv ", int(q.pv))
	get_tree().quit()
