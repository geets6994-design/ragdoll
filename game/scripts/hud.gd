class_name Hud extends CanvasLayer
## Boutons tactiles, rappels des touches, menus.
const ORANGE := Color("e65d2a")
const CLAIR := Color("f1efe9")
const NUIT := Color(0.05, 0.055, 0.065)
var jeu: Node
var perso: Perso
var stick := Vector2.ZERO
var racine: Control
var menu: Control
var couche: Control
var f_m: Font = load("res://assets/polices/barlow-500.ttf")
var f_g: Font = load("res://assets/polices/barlow-700.ttf")
var theme := Theme.new()
var doigts := {}
var base_stick := Vector2.ZERO
var tactile := false
var boutons := {}
var liste: VBoxContainer
var titre_etat: Label
var aide: Label
var dessin: Control

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	tactile = DisplayServer.is_touchscreen_available() and Reglages.mobile
	theme.default_font = f_m; theme.default_font_size = 24
	var st := func(c: Color, b := Color.TRANSPARENT, w := 0) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c; s.set_corner_radius_all(6); s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 13; s.content_margin_bottom = 13
		s.border_color = b; s.set_border_width_all(w)
		return s
	theme.set_stylebox("normal", "Button", st.call(Color(1, 1, 1, 0.09)))
	theme.set_stylebox("hover", "Button", st.call(Color(1, 1, 1, 0.16)))
	theme.set_stylebox("pressed", "Button", st.call(ORANGE))
	theme.set_stylebox("focus", "Button", st.call(Color.TRANSPARENT, ORANGE, 3))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: theme.set_color(k, "Button", CLAIR)
	theme.set_color("font_color", "Label", CLAIR)
	racine = Control.new(); racine.theme = theme
	racine.set_anchors_preset(Control.PRESET_FULL_RECT); racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)

func texte(t: String, taille := 24, gras := false, c := CLAIR) -> Label:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", taille); l.add_theme_color_override("font_color", c)
	if gras: l.add_theme_font_override("font", f_g)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func bouton(t: String, f: Callable, large := 0) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(large, 58)
	b.pressed.connect(f)
	return b

func page(opaque: bool) -> VBoxContainer:
	ferme()
	menu = Control.new(); menu.set_anchors_preset(Control.PRESET_FULL_RECT); racine.add_child(menu)
	var r := ColorRect.new(); r.color = NUIT if opaque else Color(NUIT, 0.86); r.set_anchors_preset(Control.PRESET_FULL_RECT); menu.add_child(r)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); menu.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); v.custom_minimum_size.x = 780; c.add_child(v)
	return v

func ferme() -> void:
	if menu: menu.queue_free(); menu = null

func accueil() -> void:
	if couche: couche.queue_free(); couche = null; perso = null
	get_tree().paused = false
	var v := page(true)
	v.add_child(texte("RAGDOLL", 112, true))
	var s := texte("Un corps, la gravité, et de quoi tomber.", 28, false, Color(CLAIR, 0.7)); v.add_child(s)
	v.add_child(espace(18))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
	var a := carte("Entrepôt", "Canapé, escalier, mezzanine, vitres", func(): jeu.charge("entrepot")); h.add_child(a)
	h.add_child(carte("Immeuble", "Le toit, 33 mètres plus haut", func(): jeu.charge("immeuble")))
	var p := HBoxContainer.new(); p.add_theme_constant_override("separation", 16); v.add_child(p)
	p.add_child(bouton("Réglages", func(): reglages(accueil), 382))
	p.add_child(bouton("Quitter", func(): get_tree().quit(), 382))
	a.grab_focus()

func carte(t: String, d: String, f: Callable) -> Button:
	var b := bouton("", f, 382); b.custom_minimum_size.y = 150
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 24; v.offset_right = -24
	v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(texte(t, 46, true)); v.add_child(texte(d, 22, false, Color(CLAIR, 0.75))); b.add_child(v)
	return b

func espace(h: int) -> Control:
	var c := Control.new(); c.custom_minimum_size.y = h; return c

func chargement(_o: bool) -> void:
	if couche: couche.queue_free(); couche = null; perso = null
	page(true).add_child(texte("Chargement…", 40, true))

func reglages(retour: Callable) -> void:
	var v := page(false)
	v.add_theme_constant_override("separation", 9)
	v.add_child(texte("Réglages", 52, true))
	var premier := choix(v, "Chute", "chute", [[0, "Réflexes puis mou"], [1, "Tout mou"], [2, "Muscles tendus"]])
	choix(v, "Gore", "gore", [[1, "1 · Sans sang"], [2, "2 · Un peu"], [3, "3 · Beaucoup"]])
	choix(v, "Résistance", "invincible", [[false, "Peut se casser et mourir"], [true, "Invincible"]])
	choix(v, "Graphismes", "qualite", [[0, "Légers"], [1, "Normaux"], [2, "Beaux"]])
	choix(v, "Volume", "volume", [[0.0, "Muet"], [0.45, "Moyen"], [0.9, "Fort"]])
	choix(v, "Caméra", "sensibilite", [[0.6, "Lente"], [1.0, "Normale"], [1.6, "Rapide"]])
	choix(v, "Secousses", "secousses", [[true, "Oui"], [false, "Non"]])
	v.add_child(espace(6))
	v.add_child(bouton("Retour", retour))
	premier.grab_focus()

func choix(v: Node, t: String, cle: String, opts: Array) -> Button:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	var l := texte(t, 25, true); l.custom_minimum_size.x = 150; h.add_child(l)
	var g := ButtonGroup.new()
	var pr: Button
	for o in opts:
		var b := Button.new(); b.text = o[1]; b.toggle_mode = true; b.button_group = g
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 54
		b.add_theme_font_size_override("font_size", 22)
		b.button_pressed = is_equal_approx(float(Reglages.get(cle)), float(o[0]))
		b.pressed.connect(func(): Reglages.regle(cle, o[0]))
		h.add_child(b)
		if not pr or b.button_pressed: pr = b
	return pr

func pause() -> void:
	if not perso: return
	if menu: reprend(); return
	get_tree().paused = true
	lache_tout()
	var v := page(false)
	v.add_child(texte("Pause", 60, true))
	var r := bouton("Reprendre", reprend); v.add_child(r)
	v.add_child(bouton("Remettre la map à neuf", func(): jeu.recommence()))
	v.add_child(bouton("Réglages", func(): reglages(func(): ferme(); pause())))
	v.add_child(bouton("Changer de map", func(): jeu.quitte(); accueil()))
	r.grab_focus()

func reprend() -> void:
	ferme(); get_tree().paused = false; maj()

func en_jeu(p: Perso) -> void:
	ferme()
	perso = p
	couche = Control.new(); couche.set_anchors_preset(Control.PRESET_FULL_RECT); couche.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(couche)
	liste = VBoxContainer.new(); liste.position = Vector2(34, 28); liste.add_theme_constant_override("separation", 2); couche.add_child(liste)
	titre_etat = texte("", 64, true); titre_etat.set_anchors_preset(Control.PRESET_CENTER_TOP); titre_etat.grow_horizontal = Control.GROW_DIRECTION_BOTH; titre_etat.offset_top = 70
	couche.add_child(titre_etat)
	aide = texte("", 24); aide.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); aide.offset_left = 34; aide.offset_top = -62; couche.add_child(aide)
	for l in [titre_etat, aide]:
		l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	dessin = Control.new(); dessin.set_anchors_preset(Control.PRESET_FULL_RECT); dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE; couche.add_child(dessin)
	dessin.draw.connect(dessine)
	p.blessure.connect(blesse); p.mort_subite.connect(func(): maj()); p.etat_change.connect(func(): maj())
	maj()

func blesse(t: String) -> void:
	var l := texte(t, 28, true, Color("ff8a5c"))
	l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	liste.add_child(l)
	if liste.get_child_count() > 9: liste.get_child(0).queue_free()

func maj() -> void:
	if not perso or not couche: return
	if perso.casses.is_empty():
		for c in liste.get_children(): c.queue_free()
	titre_etat.text = "Mort" if perso.mort else ""
	if not tactile:
		var g := Input.get_connected_joypads().size() > 0
		var t := func(a: String, b: String, c: String) -> String: return (a if g else b) + "  " + c
		var L := []
		match perso.etat:
			Perso.E.DEBOUT: L = [t.call("X", "F", "Tomber"), t.call("Y", "G", "Trébucher"), t.call("R2", "Maj", "Courir")]
			Perso.E.TREBUCHE: L = [t.call("X", "F", "Lâcher prise")]
			Perso.E.CHUTE: L = [t.call("A", "Espace", "Revenir au départ" if perso.mort else "Se relever")]
		L.append(t.call("L1", "R", "Ralenti")); L.append(t.call("Start", "Échap", "Menu"))
		aide.text = "      ".join(L)
	else: aide.text = ""
	dessin.queue_redraw()

func _process(_d: float) -> void:
	if tactile and couche: dessin.queue_redraw()

# ------------------------------------------------------------------ tactile
func plan() -> Dictionary:
	var s := racine.size
	var d := {"ralenti": [Vector2(s.x - 330, s.y - 100), 46.0, "Ralenti"], "menu": [Vector2(s.x - 66, 62), 36.0, "II"]}
	match perso.etat:
		Perso.E.DEBOUT:
			d["tomber"] = [Vector2(s.x - 118, s.y - 130), 80.0, "Tomber"]
			d["trebucher"] = [Vector2(s.x - 196, s.y - 292), 66.0, "Trébucher"]
		Perso.E.TREBUCHE: d["tomber"] = [Vector2(s.x - 118, s.y - 130), 80.0, "Lâcher"]
		Perso.E.CHUTE: d["lever"] = [Vector2(s.x - 118, s.y - 130), 80.0, "Départ" if perso.mort else "Se relever"]
	return d

func dessine() -> void:
	if not tactile or menu or not perso: return
	var p := plan()
	for k in p:
		var c: Vector2 = p[k][0]; var r: float = p[k][1]
		var plein: bool = k in ["tomber", "lever"]
		var gris: bool = k == "lever" and not perso.mort and not perso.peut_se_relever()
		var actif: bool = k == "ralenti" and jeu.ralenti
		dessin.draw_circle(c, r, Color(ORANGE, 0.35 if gris else 0.88) if plein or actif else Color(0.05, 0.055, 0.065, 0.55), true, -1, true)
		dessin.draw_arc(c, r, 0, TAU, 64, Color(CLAIR, 0.55), 2.0, true)
		var t: int = int(minf(27.0, r * 0.36)) if k != "menu" else 26
		var w := f_g.get_string_size(p[k][2], HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		dessin.draw_string(f_g, c + Vector2(-w * 0.5, t * 0.34), p[k][2], HORIZONTAL_ALIGNMENT_LEFT, -1, t, CLAIR)
	var b := base_stick if stick_doigt() >= 0 else Vector2(170, racine.size.y - 170)
	dessin.draw_circle(b, 92, Color(0.05, 0.055, 0.065, 0.4), true, -1, true); dessin.draw_arc(b, 92, 0, TAU, 72, Color(CLAIR, 0.4), 2.0, true)
	dessin.draw_circle(b + stick * 74, 40, Color(CLAIR, 0.75), true, -1, true)

func stick_doigt() -> int:
	for i in doigts: if doigts[i] == "stick": return i
	return -1

func lache_tout() -> void: doigts.clear(); stick = Vector2.ZERO

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.4:
		if tactile: tactile = false; lache_tout(); maj()
	elif e is InputEventScreenTouch and not tactile: tactile = true; maj()
	if not perso or menu or not tactile: return
	if e is InputEventScreenTouch:
		var pos: Vector2 = racine.get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			var p := plan()
			for k in p:
				if pos.distance_to(p[k][0]) < p[k][1] + 12.0:
					doigts[e.index] = "b"
					if k == "menu": pause()
					else: jeu.action(k)
					Input.vibrate_handheld(18)
					return
			if pos.x < racine.size.x * 0.42 and stick_doigt() < 0: doigts[e.index] = "stick"; base_stick = pos
			else: doigts[e.index] = "cam"
		else:
			if doigts.get(e.index, "") == "stick": stick = Vector2.ZERO
			doigts.erase(e.index)
	elif e is InputEventScreenDrag:
		var pos2: Vector2 = racine.get_global_transform_with_canvas().affine_inverse() * e.position
		match doigts.get(e.index, ""):
			"stick": stick = ((pos2 - base_stick) / 74.0).limit_length(1.0)
			"cam": jeu.cam.tourne(e.relative * 0.0058 * Reglages.sensibilite)
