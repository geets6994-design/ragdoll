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
var vise := false
var croix_ok := false
var croix_txt := ""
var barres: Control
var info: Label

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
	souris(false)
	if couche: couche.queue_free(); couche = null; perso = null
	get_tree().paused = false
	var v := page(true)
	v.add_child(texte("RAGDOLL", 100, true))
	var s := texte("Un corps, la gravité, et de quoi tomber.", 28, false, Color(CLAIR, 0.7)); v.add_child(s)
	v.add_child(espace(6))
	var h := GridContainer.new(); h.columns = 5; h.add_theme_constant_override("h_separation", 12); h.add_theme_constant_override("v_separation", 12); v.add_child(h)
	var a: Button
	for q in [["entrepot", "Entrepôt", "Meubles, escalier"], ["immeuble", "Immeuble", "Un toit à 33 mètres"], ["falaise", "Falaise", "Plongeon dans la mer"], ["piscine", "Piscine", "Grand bain, plongeoirs"], ["parachute", "Parachute", "Un avion, 1 100 mètres"],
			["usine", "Usine", "Friche et passerelle"], ["nuit", "Rue de nuit", "Pluie et voitures"], ["combat", "Combat", "Un ring dans une cour"], ["crash", "Crash-test", "Canon, catapulte"]]:
		var b := carte(q[1], q[2], q[0], func(): jeu.charge(q[0])); h.add_child(b)
		if not a: a = b
	h.add_child(carte("Réglages", "Gore, cinéma, images", "", func(): reglages(accueil)))
	var p := HBoxContainer.new(); p.add_theme_constant_override("separation", 16); v.add_child(p)
	p.add_child(bouton("Quitter", func(): get_tree().quit(), 300))
	a.grab_focus()

func carte(t: String, d: String, image: String, f: Callable) -> Button:
	var b := bouton("", f, 230); b.custom_minimum_size.y = 216
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 8; v.offset_right = -8; v.offset_top = 8; v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 2)
	var r := TextureRect.new(); r.custom_minimum_size.y = 124; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.clip_contents = true
	if image != "": r.texture = load("res://assets/vignettes/carte_%s.jpg" % image)
	v.add_child(r)
	v.add_child(texte(t, 32, true)); v.add_child(texte(d, 18, false, Color(CLAIR, 0.75))); b.add_child(v)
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
	choix(v, "Cinéma", "cinema", [[0, "Jamais"], [1, "Les beaux coups"], [2, "Tous les coups"]])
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
	souris(false)
	lache_tout()
	var v := page(false)
	v.add_child(texte("Pause", 60, true))
	var r := bouton("Reprendre", reprend); v.add_child(r)
	var ad := HBoxContainer.new(); ad.add_theme_constant_override("separation", 8); v.add_child(ad)
	var la := texte("Adversaire", 25, true); la.custom_minimum_size.x = 150; ad.add_child(la)
	var act: int = jeu.monde.adversaire.vivant_ia.mode if jeu.monde.adversaire else -1
	for q in [[-1, "Aucun"], [0, "Cobaye"], [1, "Il riposte"], [2, "Armé"]]:
		var b := bouton(q[1], func(): jeu.adversaire(q[0]); reprend()); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if q[0] == act: b.add_theme_stylebox_override("normal", theme.get_stylebox("pressed", "Button"))
		ad.add_child(b)
	v.add_child(bouton("Remettre la map à neuf", func(): jeu.recommence()))
	v.add_child(bouton("Réglages", func(): reglages(func(): ferme(); pause())))
	v.add_child(bouton("Changer de map", func(): jeu.quitte(); accueil()))
	r.grab_focus()

func reprend() -> void:
	ferme(); get_tree().paused = false; souris(true); maj()

func souris(prise: bool) -> void:
	if not Reglages.mobile and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if prise else Input.MOUSE_MODE_VISIBLE

func menu_objets() -> void:
	if not perso or menu: return
	get_tree().paused = true; souris(false); lache_tout()
	var v := page(false); v.custom_minimum_size.x = 1100
	v.add_child(texte("Objets", 52, true))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(1100, 540); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; v.add_child(sc)
	var g := GridContainer.new(); g.columns = 8; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); sc.add_child(g)
	var pr: Button
	for q in [["pistolet", "Pistolet"], ["batte", "Batte"], ["bouteille", "Bouteille"], ["masse", "Masse"], ["chaise", "Chaise"], ["chaise_plastique", "Chaise de jardin"], ["tabouret", "Tabouret"], ["fauteuil", "Fauteuil"],
			["canape", "Canapé"], ["table", "Table"], ["table_basse", "Table basse"], ["table_pique_nique", "Pique-nique"], ["bibliotheque", "Bibliothèque"], ["horloge", "Horloge"], ["tele", "Télé"], ["etagere", "Étagère"],
			["vase", "Vase"], ["buste", "Buste"], ["nain", "Nain de jardin"], ["canard", "Canard"], ["ballon", "Ballon"], ["carton", "Carton"], ["caisse", "Caisse"], ["grande_caisse", "Grande caisse"],
			["caisse_plastique", "Casier"], ["tonneau", "Tonneau"], ["baril", "Baril"], ["extincteur", "Extincteur"], ["poubelle", "Poubelle"], ["sac_poubelle", "Sac poubelle"], ["pneu", "Pneu"], ["echelle", "Escabeau"],
			["diable", "Diable"], ["caisse_outils", "Boîte à outils"], ["fauteuil_roulant", "Fauteuil roulant"], ["clim", "Clim"], ["barriere_beton", "Barrière béton"], ["voiture", "Voiture"],
			["fut", "Fût"], ["jerrican", "Jerrican"], ["bonbonne", "Bonbonne"], ["sac_ciment", "Sac de ciment"], ["caisse_mil", "Caisse militaire"], ["chariot_atelier", "Chariot"], ["boite_outils", "Coffre à outils"], ["panneau", "Sol glissant"],
			["bouee", "Bouée"], ["gilet", "Gilet"], ["balise", "Balise"]]:
		var b := Button.new(); b.custom_minimum_size = Vector2(130, 142); g.add_child(b)
		b.icon = load("res://assets/vignettes/%s.png" % q[0]); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = q[1]; b.add_theme_font_size_override("font_size", 18); b.clip_text = true
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb: StyleBoxFlat = theme.get_stylebox(st, "Button").duplicate(); sb.content_margin_left = 6; sb.content_margin_right = 6; sb.content_margin_top = 6; sb.content_margin_bottom = 8; b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): reprend(); jeu.commence_pose(q[0]))
		if not pr: pr = b
	v.add_child(bouton("Fermer", reprend))
	pr.grab_focus()

func croix(oui: bool, t: String) -> void:
	if oui != croix_ok or t != croix_txt: croix_ok = oui; croix_txt = t; dessin.queue_redraw()

func vide_liste() -> void: for c in liste.get_children(): c.queue_free()

func en_jeu(p: Perso) -> void:
	ferme(); souris(true)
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
	info = texte("", 34, true); info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); info.grow_horizontal = Control.GROW_DIRECTION_BOTH; info.offset_top = -150; couche.add_child(info)
	info.add_theme_constant_override("shadow_offset_y", 2); info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	p.pv_change.connect(func(): dessin.queue_redraw())
	p.blessure.connect(blesse); p.mort_subite.connect(func(): maj()); p.etat_change.connect(func(): maj())
	maj()

func blesse(t: String) -> void:
	var l := texte(t, 28, true, Color("ff8a5c"))
	l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	liste.add_child(l)
	if liste.get_child_count() > 9: liste.get_child(0).queue_free()

func maj() -> void:
	if not perso or not couche: return
	if perso.casses.is_empty() and perso.balles.is_empty(): vide_liste()
	titre_etat.text = "Mort" if perso.mort else ""
	if not perso.combat.arme(): vise = false
	if not tactile:
		var g := Input.get_connected_joypads().size() > 0
		var t := func(a: String, b: String, c: String) -> String: return (a if g else b) + "  " + c
		var L := []
		var c := perso.combat
		if jeu.pose_type != "": L = [t.call("A", "Clic", "Poser"), t.call("Croix", "Molette", "Tourner"), t.call("B", "Échap", "Finir")]
		elif perso.pilote:
			if perso.pilote.phase == "libre": L = [t.call("A", "Espace", "Ouvrir le parachute"), t.call("X", "F", "Partir en vrille")]
			else: L = [t.call("Stick bas", "S", "Freiner"), t.call("Stick haut", "Z", "Piquer")]
		else:
			match perso.etat:
				Perso.E.DEBOUT:
					if c.arme(): L = [t.call("L2", "Clic droit", "Viser"), t.call("R1", "Clic", "Tirer"), t.call("R3", "E", "Lancer")]
					elif c.porte_objet or c.porte_perso: L = [t.call("R1", "Clic", "Frapper" if c.porte_objet else "Projeter"), t.call("R3", "E", "Lancer")]
					elif c.en_garde: L = [t.call("R1", "Clic", "Poings"), t.call("B", "A", "Pied"), t.call("R3", "E", "Attraper"), t.call("L1", "R", "Ralentir et viser")]
					else: L = [t.call("A", "Espace", "Sauter"), t.call("X", "F", "Tomber"), t.call("Y", "G", "Trébucher"), t.call("R2", "Maj", "Courir"), t.call("R3", "E", "Attraper")]
				Perso.E.TREBUCHE: L = [t.call("X", "F", "Lâcher prise")]
				Perso.E.CHUTE:
					var n := perso.immerge > 0.35 and not perso.mort
					L = [t.call("Stick", "ZQSD", "Nager jusqu'au bord")] if n else [t.call("A", "Espace", "Revenir au départ" if perso.mort else "Se relever")]
					nageait = n
			if not perso.casses.is_empty() or not perso.balles.is_empty(): L.append(t.call("Croix bas", "H", "Soigner"))
			if perso.etat == Perso.E.DEBOUT: L.append(t.call("Croix haut", "Tab", "Objets"))
		L.append(t.call("Start", "Échap", "Menu"))
		aide.text = "      ".join(L)
	else: aide.text = ""
	dessin.queue_redraw()

func _process(_d: float) -> void:
	if not perso or not couche or menu: return
	if perso.etat == Perso.E.CHUTE and nageait != (perso.immerge > 0.35 and not perso.mort): maj()
	var m: Machine = jeu.machine_proche()
	var g := "A" if Input.get_connected_joypads().size() > 0 else "Espace"
	var x := ""
	if m: x = m.nom if tactile else g + "  " + m.nom
	elif perso.pilote: x = "%d m      %d km/h" % [perso.pilote.alt, absf(perso.pilote.vz) * 3.6] + ("      " + perso.pilote.message if perso.pilote.message != "" else "")
	elif jeu.monde.para and jeu.monde.para.fini and perso.t_etat < 400.0 and perso.etat == Perso.E.CHUTE and not perso.mort: x = jeu.monde.para.message
	elif perso.combat.arme(): x = "Recharge…" if perso.combat.t_recharge > 0.0 else "%d balles" % perso.combat.munitions
	if info.text != x: info.text = x
	if tactile or barre_utile(): dessin.queue_redraw()

var nageait := false
func barre_utile() -> bool: return jeu.monde and jeu.monde.adversaire != null

# ------------------------------------------------------------------ tactile
func plan() -> Dictionary:
	var s := racine.size
	var gros := Vector2(s.x - 112, s.y - 122)
	var d := {"menu": [Vector2(s.x - 62, 58), 34.0, "II"], "ralenti": [Vector2(s.x - 150, 58), 38.0, "Ralenti"]}
	var c := perso.combat
	if jeu.pose_type != "":
		d["poser"] = [gros, 76.0, "Poser"]; d["tourner"] = [Vector2(s.x - 262, s.y - 96), 50.0, "Tourner"]; d["finir"] = [Vector2(s.x - 112, s.y - 280), 50.0, "Finir"]
		return d
	if perso.pilote:
		if perso.pilote.phase == "libre": d["lever"] = [gros, 80.0, "Ouvrir"]; d["tomber"] = [Vector2(s.x - 262, s.y - 96), 54.0, "Vrille"]
		return d
	match perso.etat:
		Perso.E.DEBOUT:
			d["objets"] = [Vector2(s.x - 246, 58), 38.0, "Objets"]
			var m: Machine = jeu.machine_proche()
			if m: d["lever"] = [Vector2(s.x * 0.5, s.y - 84), 58.0, "Utiliser"]
			if c.arme():
				d["poing"] = [gros, 80.0, "Tirer"]; d["viser"] = [Vector2(s.x - 262, s.y - 96), 54.0, "Viser"]; d["attraper"] = [Vector2(s.x - 96, s.y - 280), 48.0, "Lancer"]
			elif c.porte_objet or c.porte_perso:
				d["poing"] = [gros, 80.0, "Frapper"]; d["attraper"] = [Vector2(s.x - 262, s.y - 96), 54.0, "Lancer"]
			elif c.en_garde:
				d["poing"] = [gros, 80.0, "Poings"]; d["pied"] = [Vector2(s.x - 268, s.y - 100), 56.0, "Pied"]; d["attraper"] = [Vector2(s.x - 92, s.y - 286), 50.0, "Attraper"]; d["tomber"] = [Vector2(s.x - 226, s.y - 236), 46.0, "Tomber"]
			else:
				d["tomber"] = [gros, 78.0, "Tomber"]; d["trebucher"] = [Vector2(s.x - 268, s.y - 100), 58.0, "Trébucher"]; d["attraper"] = [Vector2(s.x - 92, s.y - 286), 50.0, "Attraper"]; d["poing"] = [Vector2(s.x - 226, s.y - 236), 46.0, "Poing"]
		Perso.E.TREBUCHE: d["tomber"] = [gros, 78.0, "Lâcher"]
		Perso.E.CHUTE: d["lever"] = [gros, 78.0, "Départ" if perso.mort else "Se relever"]
	if not perso.casses.is_empty() or not perso.balles.is_empty() or perso.mort: d["soigner"] = [Vector2(s.x - 342, 58), 38.0, "Soigner"]
	return d

func dessine() -> void:
	if menu or not perso: return
	if barre_utile() and is_instance_valid(jeu.monde.adversaire):
		var L := 320.0; var x := racine.size.x * 0.5
		if tactile: L = 270.0; x = racine.size.x * 0.5 - 60.0
		for q in [[perso.pv, x - L - 14, "Toi"], [jeu.monde.adversaire.pv, x + 14, "Adversaire"]]:
			dessin.draw_rect(Rect2(q[1], 30, L, 12), Color(0, 0, 0, 0.5)); dessin.draw_rect(Rect2(q[1], 30, L * q[0] / 100.0, 12), ORANGE if q[2] == "Toi" else CLAIR)
			dessin.draw_string(f_m, Vector2(q[1], 62), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CLAIR)
	if croix_ok:
		var c := racine.size * 0.5; var col := ORANGE if croix_txt != "" else CLAIR
		dessin.draw_circle(c, 2.6, col, true, -1, true)
		for u in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: dessin.draw_line(c + u * 9, c + u * 18, col, 2.5, true)
		if croix_txt != "":
			var w2 := f_g.get_string_size(croix_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			dessin.draw_string_outline(f_g, c + Vector2(-w2 * 0.5, 56), croix_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6, Color(0, 0, 0, 0.6)); dessin.draw_string(f_g, c + Vector2(-w2 * 0.5, 56), croix_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ORANGE)
	if not tactile: return
	var p := plan()
	for k in p:
		var c: Vector2 = p[k][0]; var r: float = p[k][1]
		var plein: bool = r > 70.0
		var gris: bool = k == "lever" and perso.etat == Perso.E.CHUTE and not perso.mort and not perso.pilote and not perso.peut_se_relever()
		var actif: bool = k == "ralenti" and jeu.ralenti or k == "viser" and vise
		dessin.draw_circle(c, r, Color(ORANGE, 0.35 if gris else 0.88) if plein or actif else Color(0.05, 0.055, 0.065, 0.55), true, -1, true)
		dessin.draw_arc(c, r, 0, TAU, 64, Color(CLAIR, 0.55), 2.0, true)
		var t: int = int(clampf(r * 0.38, 15.0, 28.0)) if k != "menu" else 24
		var w := f_g.get_string_size(p[k][2], HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		dessin.draw_string(f_g, c + Vector2(-w * 0.5, t * 0.34), p[k][2], HORIZONTAL_ALIGNMENT_LEFT, -1, t, CLAIR)
	var b := base_stick if stick_doigt() >= 0 else Vector2(170, racine.size.y - 170)
	dessin.draw_circle(b, 92, Color(0.05, 0.055, 0.065, 0.4), true, -1, true); dessin.draw_arc(b, 92, 0, TAU, 72, Color(CLAIR, 0.4), 2.0, true)
	dessin.draw_circle(b + stick * 74, 40, Color(CLAIR, 0.75), true, -1, true)

func stick_doigt() -> int:
	for i in doigts: if doigts[i] == "stick": return i
	return -1

func lache_tout() -> void: doigts.clear(); stick = Vector2.ZERO; vise = false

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
					elif k == "viser": vise = not vise
					elif k == "poser": jeu.valide_pose()
					elif k == "finir": jeu.fin_pose()
					elif k == "tourner": jeu.pose_angle += PI / 8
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
