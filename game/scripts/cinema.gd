class_name Cinema extends Node3D
## Le realisateur : coupe sur un gros plan au moment du coup, ralentit presque a l'arret, puis suit la chute.
var jeu: Node
var cam := Camera3D.new()
var attr := CameraAttributesPractical.new()
var actif := false
var echelle := 1.0
var plan := ""               # nom du plan en cours
var t := 0.0                 # temps reel dans le plan
var total := 0.0
var repos_c := 0.0           # delai avant une nouvelle scene
var a: Perso
var v: Perso
var type := ""
var cote := Vector3.RIGHT
var face := Vector3.FORWARD
var bandes: Array[ColorRect] = []
var toile: CanvasLayer
var k_bandes := 0.0
var balle: MeshInstance3D
var b0 := Vector3.ZERO
var b1 := Vector3.ZERO
var b_dir := Vector3.FORWARD
var b_fin: Callable
var vu := Vector3.ZERO       # point regarde, lisse
var chute_faite := false
var pt_sol := Vector3.ZERO
var lampe := SpotLight3D.new()    # lumiere de tournage, douce, pour les gros plans

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	process_priority = 20
	add_to_group("jeu_cine")
	add_child(cam); cam.near = 0.03; cam.far = 4000; cam.attributes = attr
	lampe.spot_range = 5.0; lampe.spot_angle = 48.0; lampe.light_energy = 0.0; lampe.light_color = Color(1.0, 0.95, 0.88); lampe.light_size = 0.35; lampe.shadow_enabled = false; lampe.light_specular = 0.2; add_child(lampe)
	toile = CanvasLayer.new(); toile.layer = 3; add_child(toile)
	for i in 2:
		var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		toile.add_child(r); bandes.append(r)

func libre() -> bool: return Reglages.cinema > 0 and not actif and repos_c <= 0.0 and cam.is_inside_tree()

func finit() -> void:
	if not actif: return
	actif = false; plan = ""; echelle = 1.0; repos_c = 2.5
	if balle: balle.queue_free(); balle = null
	if b_fin.is_valid(): var f := b_fin; b_fin = Callable(); f.call()
	if is_instance_valid(jeu.cam): jeu.cam.cam.current = true; jeu.cam.point = jeu.perso.centre()
	attr.dof_blur_far_enabled = false; attr.dof_blur_near_enabled = false

func va(p: String) -> void: plan = p; t = 0.0

func net(d: float, flou := 0.09, prof := 0.35) -> void:
	# mise au point : net a d metres, flou devant et derriere
	attr.dof_blur_far_enabled = Reglages.qualite > 0; attr.dof_blur_far_distance = d + prof; attr.dof_blur_far_transition = d * 1.6
	attr.dof_blur_near_enabled = Reglages.qualite > 1; attr.dof_blur_near_distance = maxf(0.05, d - prof); attr.dof_blur_near_transition = 0.15
	attr.dof_blur_amount = flou

func degage(de: Vector3, vers_: Vector3, d: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(de, de + vers_ * (d + 0.15), 33)
	var r := cam.get_world_3d().direct_space_state.intersect_ray(q)
	return d if r.is_empty() else maxf(0.3, de.distance_to(r.position) - 0.15)

func pose_cam(p: Vector3, o: Vector3, fov: float, roulis := 0.0) -> void:
	if p.distance_to(o) < 0.02: return
	cam.global_position = p; cam.look_at(o, Vector3.UP if absf((o - p).normalized().y) < 0.97 else Vector3.FORWARD); cam.rotate_object_local(Vector3.BACK, roulis); cam.fov = fov

func demarre(p: String) -> void:
	actif = true; total = 0.0; cam.current = true; va(p)

func coup(de: Perso, vers_: Perso, ty: String) -> void:
	a = de; v = vers_; type = ty
	face = (v.global_position - a.global_position); face.y = 0; face = face.normalized()
	var gauche: bool = String(a.combat.infos(ty).membre).ends_with("_l")
	cote = Vector3.UP.cross(face) * (-1.0 if gauche else 1.0)      # du cote oppose au bras qui frappe
	var o := v.centre() + Vector3.UP * 0.35
	if degage(o, cote, 2.2) < 1.2: cote = -cote
	demarre("elan"); Sons.joue("grave", o, 0.5)

func tir(de: Perso, vers_: Perso, p0: Vector3, p1: Vector3, fin: Callable) -> void:
	a = de; v = vers_; type = "balle"; b0 = p0; b1 = p1; b_dir = (p1 - p0).normalized(); b_fin = fin; face = b_dir
	cote = Vector3.UP.cross(b_dir).normalized()
	balle = MeshInstance3D.new(); var m := CapsuleMesh.new(); m.radius = 0.0045; m.height = 0.024; m.radial_segments = 20; balle.mesh = m
	var mt := StandardMaterial3D.new(); mt.metallic = 1.0; mt.roughness = 0.24; mt.albedo_color = Color(0.85, 0.52, 0.3); balle.material_override = mt
	jeu.monde.add_child(balle); demarre("balle")

func chute(p: Perso, sol: Vector3) -> void:
	v = p; a = null; type = "chute"; pt_sol = sol
	var h := Vector3(p.vitesse().x, 0, p.vitesse().z)
	face = h.normalized() if h.length() > 1.0 else Vector3(sin(jeu.cam.lacet), 0, cos(jeu.cam.lacet)) * -1.0
	cote = Vector3.UP.cross(face)
	if degage(sol + Vector3.UP * 0.3, cote, 2.6) < 1.6: cote = -cote
	demarre("sol")

func _process(dt: float) -> void:
	var reel := minf(dt / maxf(Engine.time_scale, 0.01), 0.05)
	repos_c = maxf(0.0, repos_c - reel)
	k_bandes = move_toward(k_bandes, 1.0 if actif else 0.0, reel * 5.0)
	var H := get_viewport().get_visible_rect().size
	for i in 2:
		var h := H.y * 0.11 * smoothstep(0.0, 1.0, k_bandes)
		bandes[i].offset_top = 0.0 if i == 0 else -h; bandes[i].offset_bottom = h if i == 0 else 0.0; bandes[i].visible = h > 0.5
	lampe.visible = actif
	if not actif: guette(); return
	if not is_instance_valid(v) or not jeu.perso: finit(); return
	t += reel; total += reel
	if total > 9.0: finit(); return
	match plan:
		"elan":
			# plan taille, de profil, legerement en contre-plongee
			if a.combat.coup != type and not a.combat.touche: finit(); return
			var c: float = a.combat.infos(type).contact
			var o := (a.centre() + v.centre()) * 0.5 + Vector3.UP * 0.18
			var d := degage(o, cote, 1.9)
			echelle = 0.5
			pose_cam(o + cote * d + Vector3.DOWN * 0.22 + face * 0.25, o + Vector3.UP * 0.05, 48)
			net(d, 0.05, 0.8)
			if a.combat.t > c - 0.075: va("impact")
		"impact":
			var c2: float = a.combat.infos(type).contact
			var corps_: bool = type == "pied_haut" or a.combat.zone.begins_with("spine")
			var T := v.visage.tete()
			var o2: Vector3 = T * Vector3(0, 0.055, 0.045) if not corps_ else v.point("spine_03") + Vector3.UP * 0.05 - face * 0.24
			if t < 0.02 or vu.distance_to(o2) > 1.2: vu = o2
			vu = vu.lerp(o2, 1.0 - exp(-reel * 16.0))
			var avant_: bool = not a.combat.touche and a.combat.coup == type
			echelle = 0.13 if avant_ else lerpf(0.03, 0.075, smoothstep(0.9, 1.9, t))
			if avant_: t = minf(t, 0.6)
			var tour := t * 0.16
			var u := (cote * cos(tour) - face * ((0.95 if type == "uppercut" else 0.62) - 0.25 * sin(tour))).normalized()
			var d2 := degage(vu, u, 0.72 if not corps_ else 1.55)
			pose_cam(vu + u * d2 + Vector3.DOWN * 0.07, vu + face * 0.03, (34.0 if not corps_ else 44.0) - minf(t, 2.0) * 2.5, 0.05)
			if corps_: net(d2, 0.06, 0.6)
			else: net(d2, 0.14, 0.16)
			if not avant_ and t > 0.6 + (1.75 if type in ["uppercut", "crochet", "batte"] else 1.2):
				if v.etat == Perso.E.DEBOUT: finit(); return
				va("chute")
			elif a.combat.coup != type and not a.combat.touche: finit(); return
		"chute":
			echelle = lerpf(0.1, 0.34, smoothstep(0.0, 1.2, t))
			var o3 := v.centre()
			vu = vu.lerp(o3 + Vector3.UP * 0.12, 1.0 - exp(-reel * 5.0))
			var d3 := degage(vu, (cote * 0.85 + face * 0.5).normalized(), 2.7)
			var bas := v.global_position.y if v.etat == Perso.E.DEBOUT else minf(v.membres["foot_l"].global_position.y, v.centre().y)
			var p3 := vu + (cote * 0.85 + face * 0.5).normalized() * d3; p3.y = maxf(bas + 0.32, vu.y - 0.75)
			pose_cam(p3, vu, 46.0, -0.03); net(d3, 0.05, 1.0)
			if t > 2.3 or v.t_sol > 0.45 and t > 1.2: finit()
		"balle":
			var L := b0.distance_to(b1)
			var k := clampf(t / 1.35, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
			echelle = 0.02
			var p := b0.lerp(b1, k)
			balle.global_transform = Transform3D(Basis(cote, b_dir, cote.cross(b_dir)).rotated(b_dir, t * 60.0), p)
			var av := smoothstep(0.55, 1.0, k)
			var u4 := (-b_dir * lerpf(0.75, 0.15, av) + cote * lerpf(0.35, 0.95, av) + Vector3.UP * 0.12).normalized()
			pose_cam(p + u4 * lerpf(0.16, 0.42, av), p + b_dir * lerpf(0.12, 0.03, av), 46); net(0.2, 0.1, 0.25)
			if k >= 1.0:
				balle.queue_free(); balle = null; vu = b1
				var f := b_fin; b_fin = Callable(); f.call(); va("touche")
		"touche":
			echelle = 0.05 if t < 0.9 else 0.22
			var o5: Vector3 = v.centre() if t > 0.9 else b1
			vu = vu.lerp(o5, 1.0 - exp(-reel * 7.0))
			var d5 := degage(vu, (cote - face * 0.3).normalized(), lerpf(0.75, 2.4, smoothstep(0.6, 1.8, t)))
			pose_cam(vu + (cote - face * 0.3).normalized() * d5 + Vector3.DOWN * 0.05, vu, 42); net(d5, 0.08, 0.5)
			if t > 2.8: finit()
		"sol":
			var o6 := v.centre()
			var au_sol: bool = v.t_sol > 0.0
			echelle = 0.12 if not au_sol else lerpf(0.05, 0.45, smoothstep(0.25, 1.5, t))
			if not au_sol: t = 0.0
			vu = o6 if total < 0.05 else vu.lerp(o6, 1.0 - exp(-reel * 9.0))
			var u6 := (cote + face * 0.55).normalized()
			var d6 := degage(pt_sol + Vector3.UP * 0.3, u6, 2.5)
			pose_cam(pt_sol + u6 * d6 + Vector3.UP * 0.28, vu, 58, 0.04); net(d6, 0.04, 1.4)
			if t > 2.0 or total > 5.0: finit()
	var fort: float = {"impact": 1.5, "touche": 1.0, "chute": 0.6, "elan": 0.5}.get(plan, 0.0)
	lampe.light_energy = lerpf(lampe.light_energy, fort, 1.0 - exp(-reel * 20.0))
	lampe.global_position = cam.global_position + Vector3.UP * 0.55 + cam.global_basis.x * 0.5
	if lampe.global_position.distance_to(vu) > 0.1: lampe.look_at(vu)
	if type != "chute" and v.global_position.distance_to(cam.global_position) > 60.0: finit()

func guette() -> void:
	# une grande chute merite son plan au ras du sol
	var p: Perso = jeu.perso
	if not p or not is_instance_valid(p) or Reglages.cinema == 0: return
	if p.etat != Perso.E.CHUTE: chute_faite = false; return
	if chute_faite or repos_c > 0.0 or p.t_sol > 0.0: return
	var vit := p.vitesse()
	if p.pilote and p.pilote.phase != "libre" or vit.y > -10.5: return
	var c := p.centre()
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + vit * 0.16, 33))
	if r.is_empty() or r.normal.y < 0.6: return
	chute_faite = true; chute(p, r.position)
