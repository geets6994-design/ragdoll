extends Node3D
var monde: Monde
var perso: Perso
var cam: CameraJeu
var hud: Hud
var cine: Cinema
var ralenti := false
var fond := Color(0.05, 0.055, 0.065)
var zone_visee := ""
var pose_type := ""          # objet en cours de placement
var fantome: Node3D
var pose_angle := 0.0
var pose_ok := false
var pose_pt := Vector3.ZERO
var gachette := {}
var pose_objets: Array[Objet] = []

func _ready() -> void:
	RenderingServer.set_default_clear_color(fond)
	process_mode = PROCESS_MODE_ALWAYS
	if DirAccess.dir_exists_absolute("res://tests") and "--test" in OS.get_cmdline_user_args():
		var essai: GDScript = load("res://tests/test.gd")
		if not essai or not essai.can_instantiate(): get_tree().quit(1); return
		add_child(essai.new()); return
	hud = Hud.new(); add_child(hud)
	hud.jeu = self
	hud.accueil()

func charge(n: String) -> void:
	get_tree().paused = false
	quitte()
	if hud: hud.chargement(true)
	await get_tree().process_frame
	await get_tree().process_frame
	Objet.morceaux.clear(); pose_objets.clear()
	monde = Monde.new()
	monde.process_mode = PROCESS_MODE_PAUSABLE
	add_child(monde)
	monde.construit(n)
	perso = Perso.new()
	perso.sang = monde.sang
	monde.add_child(perso)
	perso.revivre(monde.depart, monde.cap_depart)
	if monde.adversaire: monde.adversaire.vivant_ia.cible = perso
	if n == "parachute": sac_a_dos()
	cam = CameraJeu.new(); cam.cible = perso
	monde.add_child(cam)
	cine = Cinema.new(); cine.jeu = self; monde.add_child(cine)
	cam.cam.far = 16000 if n in ["parachute", "falaise"] else 420.0; cam.cam.near = 0.12 if n == "parachute" else 0.06
	cam.recale()
	if hud: hud.en_jeu(perso)

func sac_a_dos() -> void:
	var at := BoneAttachment3D.new(); at.bone_name = "spine_03"; perso.sk.add_child(at)
	var m: Node3D = load("res://assets/lieux/sac.glb").instantiate(); at.add_child(m)
	var g := perso.rg("spine_03")
	m.transform = g.affine_inverse() * Transform3D(Basis(), Vector3(0, perso.rg("upperarm_l").origin.y - 0.14, g.origin.z - 0.155))
	for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		q.layers = 2
		for s in q.mesh.get_surface_count(): q.set_surface_override_material(s, Matieres.de(q.mesh.surface_get_material(s).resource_name.get_slice(".", 0)))

func quitte() -> void:
	ralentir(false); fin_pose()
	if monde:
		monde.queue_free()
		monde = null; perso = null; cam = null; cine = null
	Sons.vent_de_chute(0); Sons.claque(0)

func recommence() -> void: charge(monde.nom)

func adversaire(mode: int) -> void:
	var ou: Vector3 = Vector3(0, 1.03, -1.2) if monde.nom == "combat" else perso.global_position + perso.avant() * 3.0
	if monde.nom != "combat": ou = perso.place_libre(ou, perso.global_position)
	monde.ajoute_adversaire(mode, ou, perso.cap + PI)
	if monde.adversaire: monde.adversaire.vivant_ia.cible = perso
	if hud: hud.maj()

func ralentir(oui: bool) -> void: ralenti = oui

var t_mesure := 0.0
var images := 0
func fluidite(reel: float) -> void:
	# si la machine peine, l'image 3D baisse un peu en finesse ; elle remonte quand il y a de la marge
	if DisplayServer.get_name() == "headless" or "--test" in OS.get_cmdline_user_args(): return
	t_mesure += reel; images += 1
	if t_mesure < 1.5: return
	var ips := images / t_mesure; t_mesure = 0.0; images = 0
	var vp := get_viewport(); var haut: float = [0.67, 0.85, 1.0][Reglages.qualite]; var e := vp.scaling_3d_scale
	if ips < 42.0: e -= 0.08
	elif ips > 56.0: e += 0.03
	vp.scaling_3d_scale = clampf(e, 0.5, haut)

func _process(dt: float) -> void:
	var reel := dt / maxf(Engine.time_scale, 0.01)
	if cine and cine.actif: Engine.time_scale = lerpf(Engine.time_scale, cine.echelle, 1.0 - exp(-reel * 26.0))
	else: Engine.time_scale = lerpf(Engine.time_scale, 0.2 if ralenti else 1.0, 1.0 - exp(-reel * 9.0))
	if absf(Engine.time_scale - 1.0) < 0.005: Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = lerpf(0.55, 1.0, clampf((Engine.time_scale - 0.2) / 0.8, 0, 1))
	if not perso or get_tree().paused: return
	fluidite(reel)
	var vv := perso.vitesse().length() if perso.etat == Perso.E.CHUTE else 0.0
	Sons.vent_de_chute(vv); Sons.claque(vv)
	if hud: commandes(reel)
	if perso.centre().y < -20: perso.revivre(monde.depart, monde.cap_depart); cam.recale()

func viseur() -> Dictionary:
	# ce que la croix designe
	var c := cam.cam
	var d := -c.global_basis.z
	var a := c.global_position + d * (cam.d_act * 0.9)
	var ex: Array[RID] = [perso.get_rid()]
	for m in perso.membres.values(): ex.append(m.get_rid())
	if perso.combat.porte_objet: ex.append(perso.combat.porte_objet.get_rid())
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 220.0, 35, ex))
	var res := {"pt": r.position if r else a + d * 80.0, "n": r.normal if r else Vector3.UP, "col": r.collider if r else null, "perso": null, "zone": ""}
	var l: float = a.distance_to(res.pt)
	for q: Perso in get_tree().get_nodes_in_group("persos"):
		if q == perso: continue
		var x := Armes.touche_perso(q, a, d, 1.5)
		if not x.is_empty() and x[0] < l and x[0] > 0.3: l = x[0]; res.perso = q; res.zone = x[1]; res.pt = x[2]
	return res

func commandes(dt: float) -> void:
	var m := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if m.length() < 0.16: m = Vector2.ZERO
	var c := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if c.length() < 0.12: c = Vector2.ZERO
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	m = (m + k + hud.stick).limit_length(1.0)
	var vise: bool = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4 or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or hud.vise
	cam.tourne(c * c.length() * dt * (1.7 if vise else 3.0) * Reglages.sensibilite)
	perso.courir = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4 or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK) or Input.is_physical_key_pressed(KEY_SHIFT) or hud.stick.length() > 0.97
	perso.entree = m.rotated(-cam.lacet)
	if perso.pilote:
		perso.pilote.manche = m
		perso.combat.vise_arme = false
	var v := viseur()
	perso.combat.vise_arme = vise and perso.combat.arme()
	perso.combat.point_vise = v.pt
	perso.combat.inclinaison = clampf(cam.tang + 0.3, -0.2, 0.9)
	# zone visee au ralenti, ou en visant
	zone_visee = v.zone if v.perso and (ralenti or vise) else ""
	perso.combat.vise = zone_visee if v.perso and v.perso.global_position.distance_to(perso.global_position) < 4.5 else ""
	hud.croix(vise or (ralenti and (perso.combat.en_garde or perso.combat.arme())) or pose_type != "", Combat.ZONES.get(zone_visee, ""))
	if pose_type != "": suit_fantome(v)

func machine_proche() -> Machine:
	if not monde or perso.etat != Perso.E.DEBOUT: return null
	for m in monde.machines: if m.proche(perso): return m
	return null

func _unhandled_input(e: InputEvent) -> void:
	if not perso: return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START: hud.pause()
	if get_tree().paused: return
	if e is InputEventJoypadButton and e.pressed:
		if pose_type != "":
			match e.button_index:
				JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER: valide_pose(); return
				JOY_BUTTON_B: fin_pose(); return
				JOY_BUTTON_DPAD_LEFT: pose_angle += PI / 8; return
				JOY_BUTTON_DPAD_RIGHT: pose_angle -= PI / 8; return
		match e.button_index:
			JOY_BUTTON_X: action("tomber")
			JOY_BUTTON_Y: action("trebucher")
			JOY_BUTTON_A: action("lever")
			JOY_BUTTON_B: action("pied")
			JOY_BUTTON_LEFT_SHOULDER: action("ralenti")
			JOY_BUTTON_RIGHT_SHOULDER: action("poing")
			JOY_BUTTON_RIGHT_STICK: action("attraper")
			JOY_BUTTON_DPAD_UP: action("objets")
			JOY_BUTTON_DPAD_DOWN: action("soigner")
			JOY_BUTTON_BACK: action("retour")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: action("tomber")
			KEY_G: action("trebucher")
			KEY_SPACE: action("lever")
			KEY_R: action("ralenti")
			KEY_Q: action("pied")
			KEY_E: action("attraper")
			KEY_TAB: action("objets")
			KEY_H: action("soigner")
			KEY_BACKSPACE: action("retour")
			KEY_ESCAPE:
				if pose_type != "": fin_pose()
				else: hud.pause()
	elif e is InputEventMouseButton and e.pressed and not Reglages.mobile:
		if e.button_index == MOUSE_BUTTON_LEFT: valide_pose() if pose_type != "" else action("poing")
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: pose_angle += PI / 12
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: pose_angle -= PI / 12
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.tourne(e.relative * 0.0032 * Reglages.sensibilite)

func action(a: String) -> void:
	if not perso: return
	if cine and cine.actif and a in ["lever", "pied", "tomber"] and cine.total > 0.5: cine.finit(); return
	match a:
		"tomber":
			if perso.pilote and perso.pilote.phase == "libre": perso.pilote.tourne = 1.6
			else: perso.tomber()
		"trebucher": perso.trebucher()
		"lever":
			var m := machine_proche()
			if perso.mort: action("retour")
			elif perso.pilote: perso.pilote.ouvre()
			elif m: m.utilise(perso)
			elif perso.etat == Perso.E.DEBOUT: perso.sauter()
			else: perso.se_relever()
		"poing": perso.combat.poings()
		"pied": perso.combat.frappe("pied_bas" if perso.combat.vise.begins_with("thigh") or perso.combat.vise.begins_with("calf") else "pied_haut")
		"attraper": perso.combat.attrape()
		"soigner": perso.soigner()
		"objets": hud.menu_objets()
		"ralenti": ralentir(not ralenti)
		"retour":
			if monde.nom == "parachute": monde.reprend_saut()
			perso.revivre(monde.depart, monde.cap_depart); monde.sang.nettoie(); cam.recale()
			if hud: hud.vide_liste()
	if hud: hud.maj()

# ------------------------------------------------------------------ poser des objets
func commence_pose(t: String) -> void:
	fin_pose()
	pose_type = t
	fantome = Node3D.new(); monde.add_child(fantome)
	var m := MeshInstance3D.new(); m.mesh = Objet.maillages(t).values()[0]
	var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(0.95, 0.5, 0.25, 0.45); mt.emission_enabled = true; mt.emission = Color(0.9, 0.36, 0.16); mt.emission_energy_multiplier = 0.4
	m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fantome.add_child(m)
	hud.maj()

func couche_type(t: String) -> bool: return t in ["batte", "masse"]

func suit_fantome(v: Dictionary) -> void:
	var a := cam.cam.global_position
	var pt: Vector3 = v.pt
	if v.perso: pt = v.perso.global_position
	if a.distance_to(pt) > 16.0: pt = a + (pt - a).normalized() * 16.0
	var h: float = Objet.info(pose_type).taille[1] * 0.5
	var b := Basis(Vector3.UP, cam.lacet + pose_angle)
	if couche_type(pose_type): b = b * Basis(Vector3.RIGHT, PI / 2); h = 0.07
	if pose_type == "pistolet": b = b * Basis(Vector3.RIGHT, PI / 2); h = 0.03
	var n: Vector3 = v.n
	if absf(n.y) < 0.6: pt += n * maxf(Objet.info(pose_type).taille[0], Objet.info(pose_type).taille[2]) * 0.5
	fantome.global_transform = Transform3D(b, pt + Vector3.UP * (h + 0.02))

func valide_pose() -> void:
	if pose_type == "" or not fantome: return
	var o := Objet.cree(pose_type)
	monde.objets.add_child(o)
	o.global_transform = fantome.global_transform
	o.repos = 0.3
	pose_objets.append(o)
	Sons.joue("frottement", o.global_position, 0.5)
	var lim := 25 if Reglages.mobile else 70
	while pose_objets.size() > lim:
		var x = pose_objets.pop_front()
		if is_instance_valid(x) and not x.porte: x.queue_free()

func fin_pose() -> void:
	pose_type = ""
	if fantome and is_instance_valid(fantome): fantome.queue_free()
	fantome = null
	if hud: hud.maj()

func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_GO_BACK_REQUEST and perso and hud: hud.pause()
