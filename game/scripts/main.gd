extends Node3D
var monde: Monde
var perso: Perso
var cam: CameraJeu
var hud: Hud
var ralenti := false
var fond := Color(0.05, 0.055, 0.065)

func _ready() -> void:
	RenderingServer.set_default_clear_color(fond)
	process_mode = PROCESS_MODE_ALWAYS
	if DirAccess.dir_exists_absolute("res://tests") and "--test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/test.gd").new()); return
	hud = Hud.new(); add_child(hud)
	hud.jeu = self
	hud.accueil()

func charge(n: String) -> void:
	get_tree().paused = false
	quitte()
	if hud: hud.chargement(true)
	await get_tree().process_frame
	await get_tree().process_frame
	Objet.morceaux.clear()
	monde = Monde.new()
	monde.process_mode = PROCESS_MODE_PAUSABLE
	add_child(monde)
	monde.construit(n)
	perso = Perso.new()
	perso.sang = monde.sang
	monde.add_child(perso)
	perso.revivre(monde.depart, monde.cap_depart)
	cam = CameraJeu.new(); cam.cible = perso
	monde.add_child(cam)
	cam.recale()
	if hud: hud.en_jeu(perso)

func quitte() -> void:
	ralentir(false)
	if monde:
		monde.queue_free()
		monde = null; perso = null; cam = null
	Sons.vent_de_chute(0)

func recommence() -> void: charge(monde.nom)

func ralentir(oui: bool) -> void:
	ralenti = oui

func _process(dt: float) -> void:
	var reel := dt / maxf(Engine.time_scale, 0.05)
	Engine.time_scale = lerpf(Engine.time_scale, 0.2 if ralenti else 1.0, 1.0 - exp(-reel * 9.0))
	if absf(Engine.time_scale - 1.0) < 0.005: Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = lerpf(0.55, 1.0, clampf((Engine.time_scale - 0.2) / 0.8, 0, 1))
	if not perso or get_tree().paused: return
	Sons.vent_de_chute(perso.vitesse().length() if perso.etat == Perso.E.CHUTE else 0.0)
	if hud: commandes(reel)
	if perso.centre().y < -20: perso.revivre(monde.depart, monde.cap_depart); cam.recale()

func commandes(dt: float) -> void:
	var m := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if m.length() < 0.16: m = Vector2.ZERO
	var c := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if c.length() < 0.12: c = Vector2.ZERO
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	m = (m + k + hud.stick).limit_length(1.0)
	cam.tourne(c * c.length() * dt * 3.0 * Reglages.sensibilite)
	perso.courir = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4 or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK) or Input.is_physical_key_pressed(KEY_SHIFT) or hud.stick.length() > 0.97
	perso.entree = m.rotated(-cam.lacet)

func _unhandled_input(e: InputEvent) -> void:
	if not perso: return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_START: hud.pause()
	if get_tree().paused: return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_X: action("tomber")
			JOY_BUTTON_Y: action("trebucher")
			JOY_BUTTON_A: action("lever")
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER: action("ralenti")
			JOY_BUTTON_BACK: action("retour")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: action("tomber")
			KEY_G: action("trebucher")
			KEY_SPACE: action("lever")
			KEY_R: action("ralenti")
			KEY_BACKSPACE: action("retour")
			KEY_ESCAPE: hud.pause()
	elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Reglages.mobile:
		cam.tourne(e.relative * 0.005 * Reglages.sensibilite)

func action(a: String) -> void:
	if not perso: return
	match a:
		"tomber": perso.tomber()
		"trebucher": perso.trebucher()
		"lever":
			if perso.mort: action("retour")
			else: perso.se_relever()
		"ralenti": ralentir(not ralenti)
		"retour": perso.revivre(monde.depart, monde.cap_depart); monde.sang.nettoie(); cam.recale()
	hud.maj()

func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_GO_BACK_REQUEST and perso and hud: hud.pause()
