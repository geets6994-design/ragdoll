class_name Combat extends RefCounted
## Coups, garde, prises et objets en main. Un par personnage.
static var temps := {}
const PORTEE := {"direct_g": 0.80, "direct_d": 0.84, "crochet": 0.66, "uppercut": 0.60, "pied_haut": 0.98, "pied_bas": 0.86, "batte": 0.95, "lancer": 9.0}
const FORCE := {"direct_g": 10.0, "direct_d": 16.0, "crochet": 24.0, "uppercut": 38.0, "pied_haut": 32.0, "pied_bas": 18.0, "batte": 40.0}
const ZONES := {"head": "Tête", "spine_03": "Côtes", "spine_02": "Ventre", "pelvis": "Bassin", "upperarm_l": "Bras gauche", "upperarm_r": "Bras droit", "lowerarm_l": "Avant-bras gauche",
	"lowerarm_r": "Avant-bras droit", "thigh_l": "Cuisse gauche", "thigh_r": "Cuisse droite", "calf_l": "Tibia gauche", "calf_r": "Tibia droit"}
var p: Perso
var en_garde := false
var k_garde := 0.0
var sens_marche := 1.0
var cible_regard := Vector3.INF
var porte_perso: Perso
var porte_objet: Objet
var prise: AnimatableBody3D
var coup := ""
var t := 0.0
var touche := false
var cible: Perso
var zone := ""
var vise := ""                 # zone choisie au ralenti
var suite := 0
var t_suite := 0.0
var chaud := 0.0
var inclinaison := 0.0         # visee verticale pour lancer
var but_monde := Vector3.INF
# --- pistolet
var vise_arme := false         # le joueur ou l'IA pointe
var point_vise := Vector3.ZERO
var leve := 0.0
var munitions := 12
var t_tir := 0.0
var t_recharge := 0.0
var recul := 0.0
var tombe_prevu := false
var pare_prevu := false
var rate := false
var arme_t := Transform3D()       # ou se trouve le pistolet, les mains le suivent

func arme() -> bool: return porte_objet != null and is_instance_valid(porte_objet) and porte_objet.type == "pistolet"

func infos(n: String) -> Dictionary:
	if temps.is_empty(): temps = JSON.parse_string(FileAccess.get_file_as_string("res://assets/coups.json"))
	return temps[n]

func occupe() -> bool: return coup != ""

func proche(portee: float, angle := 0.1) -> Perso:
	var m: Perso = null
	var best := portee
	for q: Perso in p.get_tree().get_nodes_in_group("persos"):
		if q == p or not q.is_inside_tree(): continue
		var d := q.centre() - p.global_position; d.y = 0
		if d.length() > best or absf(q.centre().y - p.global_position.y - 1.0) > 1.4: continue
		if d.length() > 0.5 and d.normalized().dot(p.avant()) < angle: continue
		best = d.length(); m = q
	return m

func poings() -> void:
	if arme(): tire(); return
	# direct gauche, direct droit, crochet, uppercut : l'enchainement monte en puissance
	if coup != "": 
		if t > float(infos(coup).contact): t_suite = 9.0
		return
	if t_suite > 1.1: suite = 0
	frappe(["direct_g", "direct_d", "crochet", "uppercut"][suite])
	suite = (suite + 1) % 4

func frappe(type: String) -> bool:
	if p.etat != Perso.E.DEBOUT or coup != "" or p.jambe_cassee() == "2": return false
	if porte_perso: lance_perso(); return true
	if arme() and type != "lancer" and not type.begins_with("pied"): return tire()
	zone = vise
	if porte_objet and type != "lancer" and not arme(): type = "batte"
	elif zone.begins_with("thigh") or zone.begins_with("calf"): type = "pied_bas"
	var mb: String = infos(type).membre
	var c := p.casses
	if mb.begins_with("hand"):
		var s := mb.right(2); var o := "_l" if s == "_r" else "_r"
		if c.has("upperarm" + s) or c.has("lowerarm" + s):
			if c.has("upperarm" + o) or c.has("lowerarm" + o) or porte_objet: return false
			type = "direct_g" if o == "_l" else ["direct_d", "uppercut"].pick_random()
	elif p.jambe_cassee() != "": return false
	coup = type; t = 0.0; touche = false; chaud = 3.0; t_suite = 0.0
	cible = proche(float(PORTEE.get(type, 0.9)) + 0.85, -0.2 if en_garde else 0.25)
	rate = false
	if cible and type != "lancer":
		pare_prevu = cible.combat.en_garde and cible.etat == Perso.E.DEBOUT and not type in ["uppercut", "batte"] and randf() < (0.3 if not cible.joueur else 0.12)
		tombe_prevu = not pare_prevu and cible.etat == Perso.E.DEBOUT and randf() < chance_tomber(type, cible)
		var ci: Cinema = p.get_tree().get_first_node_in_group("jeu_cine") as Cinema
		if ci and ci.libre() and cible.etat == Perso.E.DEBOUT and (p.joueur or cible.joueur) and not pare_prevu and (tombe_prevu and type in ["uppercut", "crochet", "pied_haut", "batte"] or Reglages.cinema == 2): ci.coup(p, cible, type)
	Sons.joue("frottement", p.centre(), 0.35, 1.3)
	return true

func elan() -> Vector3:
	if coup == "": return Vector3.INF
	var c: float = infos(coup).contact
	if t > c or coup == "lancer": return Vector3.ZERO
	if not cible: return p.avant() * (0.9 if coup != "pied_haut" else 0.4)
	var d := cible.global_position - p.global_position if cible.etat == Perso.E.DEBOUT else cible.centre() - p.global_position
	d.y = 0
	return d.normalized() * clampf((d.length() - float(PORTEE[coup]) * 0.94) / maxf(c - t, 0.05), -1.5, 3.4)

func avance(dt: float) -> void:
	chaud = maxf(0.0, chaud - dt); t_suite += dt
	var adv := proche(4.8, -1.1)
	var debout := p.etat == Perso.E.DEBOUT
	en_garde = debout and (p.vivant_ia == null or p.vivant_ia.mode == 1) and porte_perso == null and porte_objet == null and p.jambe_cassee() == "" and (chaud > 0.0 or adv != null and adv.etat == Perso.E.DEBOUT and (adv.vivant_ia == null or adv.vivant_ia.mode == 1 or adv.global_position.distance_to(p.global_position) < 2.2)) and not (p.courir and p.vit > 2.7 and chaud <= 0.0)
	t_tir = maxf(0.0, t_tir - dt)
	if t_recharge > 0.0:
		t_recharge -= dt
		if t_recharge <= 0.0: munitions = 12; Sons.joue("arme", p.centre(), 0.6); p.etat_change.emit()
	recul = move_toward(recul, 0.0, dt * 5.0)
	leve = move_toward(leve, 1.0 if arme() and debout and (vise_arme or t_tir > 0.0) and coup == "" else 0.0, dt * 6.0)
	k_garde = move_toward(k_garde, 1.0 if en_garde else 0.0, dt * 5.0)
	cible_regard = Vector3.INF
	if debout and adv and (en_garde or coup != "") and coup != "lancer": cible_regard = adv.centre()
	if coup != "" and cible and coup != "lancer": cible_regard = cible.centre()
	if arme() and debout and (vise_arme or t_tir > 0.0): cible_regard = point_vise
	if debout:
		var f := 1.0 if en_garde or coup.begins_with("direct") or coup in ["crochet", "uppercut"] else 0.85 if porte_objet and porte_objet.type == "batte" else 0.55 if p.vit > 2.5 else 0.28
		for s in Perso.S2: if not (p.casses.has("upperarm" + s) or p.casses.has("lowerarm" + s)): p.poing[s] = f
	elif p.etat == Perso.E.CHUTE: p.poing = {"_l": 0.18, "_r": 0.18}
	if coup != "":
		if not debout: coup = ""
		else:
			var i := infos(coup)
			t += dt * (1.1 if coup != "lancer" else 1.35)
			if not touche and t >= float(i.contact): touche = true; contact()
			if coup != "" and t >= float(i.duree): coup = ""
	if porte_objet: tient_objet()
	else: p.gachette = false; arme_t = Transform3D()
	if porte_perso:
		if not is_instance_valid(porte_perso) or not debout: lache()
		else: prise.global_position = p.global_position + p.avant() * 0.55 + Vector3.UP * 1.22

func main_monde(s: String) -> Transform3D: return p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["hand" + s])

func vers_sk(x: Vector3) -> Vector3: return p.sk.global_transform.affine_inverse() * x

func pose_coup(_dt: float) -> void:
	if coup != "":
		var i := infos(coup)
		var c: float = i.contact; var d: float = i.duree
		var w := smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(d - 0.2, d, t))
		p.pose = p.melange(p.pose, p.lit(coup, t), w)
		if cible and coup != "lancer" and is_instance_valid(cible):
			# le poing ou le pied va exactement ou on vise
			var pt := point_impact(cible)
			var k := smoothstep(c - 0.17, c, t) * (1.0 - smoothstep(c + 0.07, c + 0.2, t)) * 0.98
			var dir := (pt - p.point("spine_03")).normalized()
			if coup == "uppercut": dir = (Vector3.UP * 0.97 + p.avant() * 0.24).normalized()
			elif coup == "crochet": dir = (Vector3.UP.cross(p.avant()) * -0.85 + p.avant() * 0.45).normalized()
			var s: String = String(i.membre).right(2)
			if String(i.membre).begins_with("hand"): 
				p.ik("upperarm" + s, "lowerarm" + s, "hand" + s, vers_sk(pt - dir * 0.115), minf(1.0, k * 1.1) if porte_objet == null else k * 0.4)
				if porte_objet == null: p.oriente_main(s, dir, (Vector3.UP.cross(p.avant()) * (1.0 if s == "_l" else -1.0)) if coup == "uppercut" else Vector3.UP, k)
			else:
				# la semelle s'arrete sur la peau : ventre a 13 cm du centre, tibia a 6 cm
				var haut := coup == "pied_haut" and not zone.begins_with("calf")
				var h := pt - p.point("pelvis"); h.y *= 0.4; h = h.normalized()
				p.ik("thigh" + s, "calf" + s, "foot" + s, vers_sk(pt - h * (0.235 if haut else 0.13)), minf(1.0, k * 1.15))
				if haut: p.oriente_pied(s, Vector3.UP * 0.92 + h * 0.3, minf(1.0, k * 1.1))
		return
	var M := Basis(Vector3.UP, p.cap)
	if porte_perso:
		for s in Perso.S2:
			var sg := 1.0 if s == "_l" else -1.0
			p.ik("upperarm" + s, "lowerarm" + s, "hand" + s, vers_sk(p.global_position + M * Vector3(sg * 0.13, 1.24, 0.44)), 0.95); p.oriente_main(s, M * Vector3(-sg * 0.3, 0.1, 1), M * Vector3(-sg, 0.6, 0), 0.9); p.poing[s] = 0.75
	elif porte_objet:
		var ta := p._taille(porte_objet)
		if porte_objet.type == "pistolet":
			pass      # voir apres_pose
		elif porte_objet.type == "batte":
			p.ik("upperarm_r", "lowerarm_r", "hand_r", vers_sk(p.global_position + M * Vector3(-0.27, 1.12, 0.27)), 0.8)
		else:
			var l := minf(maxf(ta.x, ta.z), 1.0) * 0.5
			for s in Perso.S2:
				var sg := 1.0 if s == "_l" else -1.0
				if not p.casses.has("upperarm" + s) and not p.casses.has("lowerarm" + s):
					p.ik("upperarm" + s, "lowerarm" + s, "hand" + s, vers_sk(p.global_position + M * Vector3(sg * clampf(l, 0.1, 0.36), 1.06, 0.33)), 0.95); p.oriente_main(s, M * Vector3(-sg * 0.15, 0, 1), Vector3.UP, 0.9)

func tient_objet() -> void:
	if not is_instance_valid(porte_objet) or porte_objet.casse: porte_objet = null; return
	if p.etat != Perso.E.DEBOUT: lache(); return
	var o := porte_objet
	var ta := p._taille(o)
	if o.type == "pistolet":
		if arme_t == Transform3D(): arme_t = main_monde("_r").orthonormalized()
		o.global_transform = arme_t
		o.pieces(recul, t_tir > 0.0 and leve > 0.8)
	elif o.type == "batte":
		var h := main_monde("_r")
		var g := p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["index_01_r"]).origin
		var q := p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["pinky_01_r"]).origin
		var y := (g - q).normalized()
		var x := y.cross(p.avant()).normalized()
		o.global_transform = Transform3D(Basis(x, y, x.cross(y)), (g + q) * 0.5 + h.basis.orthonormalized() * Vector3(0, 0.02, 0) + y * ta.y * 0.38)
	elif coup != "":
		var a := (main_monde("_l").origin + main_monde("_r").origin) * 0.5 if coup != "batte" else main_monde("_r").origin
		o.global_transform = Transform3D(Basis(Vector3.UP, p.cap) * Basis(Vector3.RIGHT, 0.5), a + p.avant() * 0.22)
	else:
		o.global_transform = o.global_transform.interpolate_with(Transform3D(Basis(Vector3.UP, p.cap + (PI * 0.5 if ta.z > ta.x * 1.3 else 0.0)), p.global_position + p.avant() * (0.3 + minf(ta.x, ta.z) * 0.5) + Vector3.UP * (1.06 + ta.y * 0.12)), 0.35)

func apres_pose() -> void:
	# apres toutes les retouches du corps : rien ne decale plus les mains
	if arme() and coup == "" and not porte_perso: place_pistolet(Basis(Vector3.UP, p.cap)); tient_objet()

func place_pistolet(M: Basis) -> void:
	# il vise avec les yeux : l'arme vient dans l'axe du regard, les deux mains autour de la crosse
	var g := p.glob_pose("spine_03")
	var ep: Vector3 = p.sk.global_transform * (g["spine_03"][1] as Vector3) + Vector3.UP * 0.2
	var k := smoothstep(0.0, 1.0, leve)
	var dv := (point_vise - ep).normalized() if leve > 0.01 else M.z
	# au repos : canon vers le sol, devant la hanche, a deux mains
	var seul: bool = p.mal != "" or p.casses.has("upperarm_l") or p.casses.has("lowerarm_l") or p.vit > 2.4 and leve < 0.1
	var bas := ep + M * (Vector3(-0.06, -0.46, 0.30) if not seul else Vector3(-0.24, -0.52, 0.16))
	var db := (M * Vector3(0.12 if not seul else -0.05, -0.8, 0.62)).normalized()
	var haut := ep + dv * (0.54 - recul * 0.075) + Vector3.UP * 0.075 + dv.cross(Vector3.UP).normalized() * 0.10
	var dir := db.slerp(dv, k).normalized()
	var dr := dir.cross(Vector3.UP).normalized()
	dir = dir.rotated(dr, recul * 0.26 * k)
	var hb := dr.cross(dir)
	var B := Basis(dir, hb, dr)
	var crosse := bas.lerp(haut, k)
	arme_t = Transform3D(B, crosse - B * Vector3(-0.066, -0.028, 0.0))
	p.ik("upperarm_r", "lowerarm_r", "hand_r", vers_sk(crosse - dir * 0.102 + hb * 0.052 - dr * 0.006), 1.0)
	p.oriente_main("_r", dir * 0.96 - hb * 0.30 , hb + dir * 0.30 - dr * 0.15, 1.0)
	p.poing["_r"] = 0.74; p.gachette = true
	if not seul:
		p.ik("upperarm_l", "lowerarm_l", "hand_l", vers_sk(crosse - dir * 0.078 + hb * 0.014 - dr * 0.060), 1.0)
		p.oriente_main("_l", dir * 0.78 + dr * 0.55 - hb * 0.22, hb + dir * 0.35, 1.0)
		p.poing["_l"] = 0.6

func zone_type() -> String: return {"pied_bas": "calf_l", "pied_haut": "spine_03", "direct_g": "head", "batte": "head"}.get(coup, "head")

func point_impact(q: Perso) -> Vector3:
	# menton, joue ou nez selon le coup
	var z := zone if zone != "" else zone_type()
	if z != "head": return q.point(z)
	var T := q.visage.tete()
	match coup:
		"uppercut": return T * Vector3(0, -0.045, 0.066)
		"crochet": return T * Vector3(0.062 if (T.affine_inverse() * p.centre()).x > 0 else -0.062, 0.03, 0.05)
	return T * Vector3(0, 0.055, 0.1)

func chance_tomber(ty: String, q: Perso) -> float:
	return float({"direct_g": 0.05, "direct_d": 0.22, "crochet": 0.45, "uppercut": 1.0, "pied_haut": 0.85, "pied_bas": 0.5, "batte": 0.95}[ty]) + (1.0 - q.pv / 100.0) * 0.9

func bout_membre() -> Vector3:
	# le bout reel du poing, du pied ou de l'objet tenu
	var m: String = infos(coup).membre
	if porte_objet: return porte_objet.global_position
	var g := p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["middle_01" + m.right(2) if m.begins_with("hand") else "ball" + m.right(2)])
	return g.origin

func contact() -> void:
	if coup == "lancer": lance_objet(); return
	var z := zone if zone != "" else zone_type()
	var f: float = FORCE[coup]
	if porte_objet: f = clampf(18.0 + porte_objet.mass * 4.0, 22.0, 60.0)
	if cible and is_instance_valid(cible):
		var pt := point_impact(cible)
		var d := pt - p.global_position; d.y = 0
		var ecart := bout_membre().distance_to(pt)
		# rien ne touche si le poing n'est pas vraiment sur lui
		if ecart > (0.24 if porte_objet == null and String(infos(coup).membre).begins_with("hand") else 0.42 if porte_objet == null else 0.85): rate = true
		else:
			var dir := (cible.centre() - p.global_position); dir.y = 0
			cible.combat.encaisse(coup, z, dir.normalized(), f, pt, p)
			if porte_objet: porte_objet.choque(4.5 + randf() * 2.0, pt)
			if p.joueur: Input.start_joy_vibration(0, 0.4, 0.8, 0.12); p.get_tree().call_group("camera", "secoue", f / 70.0)
			return
	# sinon, ce qui se trouve devant
	if rate: Sons.joue("air_coup", p.centre(), 0.5, 1.3)
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new(); s.radius = 0.32; q.shape = s
	q.transform.origin = p.global_position + p.avant() * 0.75 + Vector3.UP * (0.55 if coup == "pied_bas" else 1.15)
	q.collision_mask = 3
	for r in p.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var o = r.collider
		if o == porte_objet: continue
		if o is Objet:
			o.choque(3.0 + f * 0.09, q.transform.origin)
			o.sleeping = false
			o.apply_impulse((p.avant() + Vector3.UP * 0.25) * minf(f * 1.4, o.mass * 7.0), q.transform.origin - o.global_position)
			if porte_objet: porte_objet.choque(4.5, q.transform.origin)
			return
		elif porte_objet: porte_objet.choque(4.0, q.transform.origin); return
		elif String(infos(coup).membre).begins_with("hand"):
			# un mur, a main nue
			Sons.joue("chair", q.transform.origin, 0.6)
			if randf() < f / 90.0: p.fracture(infos(coup).membre, q.transform.origin)
			return

func encaisse(type: String, z: String, dir: Vector3, f: float, pt: Vector3, de: Perso) -> void:
	if p.etat == Perso.E.RELEVE: p.fige(false); p.lance_corps(); p.etat = Perso.E.CHUTE
	var haut := z == "head"
	if de.combat.pare_prevu and de.combat.cible == p and p.etat == Perso.E.DEBOUT:
		Sons.joue("tissu", pt, 0.6); p.secousse_v += dir * 2.0; p.velocity += dir * 0.8; return
	if vivant(): p.vivant_ia.fache = true
	Sons.joue("chair", pt, clampf(0.35 + f / 45.0, 0.0, 1.0), 1.15 - f / 130.0)
	if f > 20: Sons.joue("corps", pt, 0.5)
	if haut:
		var axe := Vector3.UP * 0.8 + dir * 0.5 if type == "uppercut" else dir
		p.visage.choc(pt, axe.normalized(), clampf(f / 34.0, 0.25, 1.15))
		if f > 14.0:
			var bouche := p.visage.tete() * Visage.TETE_BOUCHE
			Sang.gerbe(p.get_parent(), bouche, (axe + Vector3.UP * 0.25).normalized(), int(clampf(f, 14, 40)))
			if Reglages.gore >= 2 and f > 20.0: Sang.gerbe(p.get_parent(), bouche, axe.normalized(), 14 if Reglages.gore == 2 else 40, 1.0)
	else: p.visage.douleur = maxf(p.visage.douleur, 0.5 + f / 50.0)
	if type == "batte": Sons.joue("bois", pt, 0.8)
	if not Reglages.invincible: p.pv = maxf(0.0, p.pv - f * (1.2 if haut else 0.8) * (0.55 if p.joueur else 1.0))
	p.pv_change.emit()
	if randf() < 0.5: Sons.joue("voix", pt, 0.45)
	if Reglages.gore >= 2 and haut and f > 14 and randf() < f / 34.0: p.sang.gouttes(pt, (dir + Vector3.UP * 0.35).normalized(), 3.0 + f * 0.1)
	# fractures selon la zone visee
	var risque := {"direct_g": 0.02, "direct_d": 0.06, "crochet": 0.10, "uppercut": 0.12, "pied_haut": 0.2, "pied_bas": 0.2, "batte": 0.5}[type] as float
	if p.casses.is_empty() == false: risque *= 0.7
	var os := z
	var tombe: bool = de.combat.tombe_prevu if de.combat.cible == p else randf() < chance_tomber(type, p)
	if p.pv <= 0.0: tombe = true
	if p.etat == Perso.E.DEBOUT and tombe:
		lache()
		p.lance_corps()
		p.dir_chute = dir
		p.etat = Perso.E.CHUTE
		p.sonne = {"uppercut": 1.0, "batte": 1.1, "crochet": 0.7}.get(type, 0.35)
		if p.pv <= 0.0: p.sonne = 5.0
		var lat := Vector3.UP.cross(dir) * (-1.0 if de.combat.infos(type).membre == "hand_l" else 1.0)
		var k := f / 24.0
		var V := {}
		match type:
			"uppercut": V = {"head": Vector3.UP * 3.3 + dir * 2.4, "spine_03": Vector3.UP * 2.3 + dir * 1.9, "spine_02": Vector3.UP * 1.9 + dir * 1.5, "pelvis": Vector3.UP * 1.7 + dir * 1.2, "upperarm_l": Vector3.UP * 1.8 + dir, "upperarm_r": Vector3.UP * 1.8 + dir, "thigh_l": Vector3.UP * 1.2 + dir * 0.6, "thigh_r": Vector3.UP * 1.2 + dir * 0.6}; k = 1.0
			"crochet": V = {"head": lat * 3.6 + dir * 1.1, "spine_03": lat * 1.7 + dir * 0.9, "spine_02": lat * 0.8 + dir * 0.6}
			"pied_haut": V = {"spine_03": dir * 3.2 + Vector3.UP * 0.5, "head": dir * 2.2, "spine_02": dir * 3.0, "pelvis": dir * 2.2, "thigh_l": dir * 1.0, "thigh_r": dir * 1.0}
			"pied_bas": V = {z: dir * 6.0, "thigh_l": dir * 2.2, "thigh_r": dir * 1.6, "pelvis": dir * 0.4, "spine_03": -dir * 0.9, "head": -dir * 1.0}; k = 1.0
			_: V = {"head": dir * 3.4 + lat * 0.8, "spine_03": dir * 1.9, "spine_02": dir * 1.2, "pelvis": dir * 0.6}
		if type != "uppercut" and type != "pied_bas" and not V.has(z): V[z] = dir * 4.0
		for n in V: p.membres[n].linear_velocity += V[n] * k
		p.etat_change.emit()
	elif p.etat == Perso.E.DEBOUT:
		p.secousse_v += (dir + (Vector3.UP * 0.2)) * f * 0.42
		p.velocity += dir * f * 0.055
		if coup != "" and not touche and f > 14: coup = ""
	else:
		var m: Membre = p.membres.get(z, p.membres["spine_03"])
		m.linear_velocity += (dir + Vector3.UP * 0.3) * f * 0.14
		p.membres["spine_03"].linear_velocity += dir * f * 0.03
	if randf() < risque and p.membres.has(os) and os != "pelvis":
		if os == "head": p.blessure.emit("Mâchoire cassée"); Sons.joue("os", pt, 0.9)
		else: p.fracture(os, pt)

func tire() -> bool:
	if p.etat != Perso.E.DEBOUT or t_tir > 0.0 and leve < 0.8: return false
	if t_recharge > 0.0: return false
	if munitions <= 0:
		t_recharge = 1.5; Sons.joue("arme", p.centre(), 0.7); return false
	if leve < 0.75:
		# le temps de lever le bras, le coup part tout seul
		if t_tir <= 0.0:
			t_tir = 1.0
			p.get_tree().create_timer(0.2).timeout.connect(func(): if is_instance_valid(p) and arme(): leve = 1.0; t_tir = 0.0; tire())
		return false
	munitions -= 1; t_tir = 0.55; recul = 1.0
	var bouche := arme_t * Vector3(0.122, 0.047, 0)
	var dir := (point_vise - bouche).normalized()
	Armes.eclair(p.get_parent(), bouche, dir)
	Sons.joue("tir", bouche, 1.0)
	Armes.douille(p.get_parent(), arme_t)
	p.secousse_v -= dir * 1.6
	if p.joueur: Input.start_joy_vibration(0, 0.6, 0.9, 0.1); p.get_tree().call_group("camera", "secoue", 0.35)
	# camera embarquee : la balle qui va tuer, ou une sur quatre
	var ci: Cinema = p.get_tree().get_first_node_in_group("jeu_cine") as Cinema
	var x := Armes.prevoit(p, bouche, dir)
	if ci and ci.libre() and p.joueur and not x.is_empty() and bouche.distance_to(x[2]) > 1.6 and (x[1] == "head" or randf() < 0.25 or Reglages.cinema == 2):
		var ip := p.get_instance_id(); var pr := p.get_parent().get_instance_id()
		ci.tir(p, x[3], bouche, x[2], func(): if is_instance_id_valid(ip) and is_instance_id_valid(pr): Armes.trace(instance_from_id(ip), bouche, dir))
	else: Armes.trace(p, bouche, dir)
	p.etat_change.emit()
	return true

func vivant() -> bool: return p.vivant_ia != null

# ------------------------------------------------------------------ prises et objets
func attrape() -> void:
	if p.etat != Perso.E.DEBOUT or coup != "": return
	if porte_perso: lance_perso(); return
	if porte_objet: frappe("lancer"); return
	if p.casses.has("upperarm_r") or p.casses.has("lowerarm_r"): return
	var q := proche(1.35, 0.2)
	if q and q.etat != Perso.E.RELEVE and not q.tenu_par: prend_perso(q); return
	var best := 1.45
	var o: Objet = null
	for x in p.get_parent().get("objets").get_children() if p.get_parent().get("objets") else []:
		if not x is Objet or x.petit or x.freeze or x.mass > 26.0 or x.porte: continue
		var d: Vector3 = x.global_position - p.global_position
		if absf(d.y) > 1.7: continue
		d.y = 0
		var l := d.length() - minf(p._taille(x).x, p._taille(x).z) * 0.4
		if l < best and (l < 0.4 or d.normalized().dot(p.avant()) > 0.1): best = l; o = x
	if o: prend_objet(o)

func prend_objet(o: Objet) -> void:
	porte_objet = o; o.porte = true
	o.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; o.freeze = true
	o.collision_layer = 0; o.collision_mask = 0
	Sons.joue("frottement", o.global_position, 0.5)
	p.etat_change.emit()

func libere(o: Objet, v: Vector3, w := Vector3.ZERO) -> void:
	o.freeze = false; o.collision_layer = 2; o.collision_mask = 47; o.porte = false; o.sleeping = false
	o.linear_velocity = v; o.angular_velocity = w; o.v_avant = v; o.repos = 0.0
	o.add_collision_exception_with(p)
	var io := o.get_instance_id(); var ip := p.get_instance_id()
	p.get_tree().create_timer(0.5).timeout.connect(func(): if is_instance_id_valid(io) and is_instance_id_valid(ip): (instance_from_id(io) as Objet).remove_collision_exception_with(instance_from_id(ip)))

func lance_objet() -> void:
	if not porte_objet or not is_instance_valid(porte_objet): porte_objet = null; return
	var o := porte_objet; porte_objet = null
	var v := clampf(13.0 / (1.0 + o.mass * 0.09), 5.0, 12.5)
	libere(o, p.avant() * v * cos(inclinaison) + Vector3.UP * (v * sin(inclinaison) + 1.6), Basis(Vector3.UP, p.cap) * Vector3(randf_range(3, 7), 0, randf_range(-2, 2)))
	Sons.joue("frottement", o.global_position, 0.7, 1.4)
	p.etat_change.emit()

func prend_perso(q: Perso) -> void:
	if q.etat == Perso.E.DEBOUT or q.etat == Perso.E.TREBUCHE:
		q.combat.lache()
		if q.etat == Perso.E.DEBOUT: q.lance_corps()
		q.etat = Perso.E.CHUTE
	porte_perso = q; q.tenu_par = p; q.t_etat = 0.0
	prise = AnimatableBody3D.new(); prise.sync_to_physics = false; prise.collision_layer = 0; prise.collision_mask = 0
	p.get_parent().add_child(prise)
	var ch: Membre = q.membres["spine_03"]
	prise.global_position = ch.global_position
	var j := PinJoint3D.new()
	prise.add_child(j); j.global_position = ch.global_position
	j.node_a = j.get_path_to(prise); j.node_b = j.get_path_to(ch)
	for m in q.membres.values(): m.add_collision_exception_with(p)
	if q.vivant_ia: q.vivant_ia.fache = true
	Sons.joue("frottement", ch.global_position, 0.8)
	q.etat_change.emit(); p.etat_change.emit()

func lance_perso() -> void:
	var q := porte_perso
	lache()
	if not q: return
	for m: Membre in q.membres.values(): m.linear_velocity = m.linear_velocity * 0.3 + p.avant() * 6.4 * cos(inclinaison) + Vector3.UP * (2.6 + 5.0 * sin(maxf(0.0, inclinaison)))
	q.membres["head"].linear_velocity += p.avant() * 1.4
	q.dir_chute = p.avant()
	p.secousse_v += p.avant() * 3.0
	Sons.joue("voix", q.centre(), 0.6)
	chaud = 2.0

func lache() -> void:
	coup = ""
	if porte_objet:
		var o := porte_objet; porte_objet = null
		if is_instance_valid(o) and not o.casse: libere(o, p.velocity * 0.6)
	if porte_perso:
		var q := porte_perso; porte_perso = null
		if is_instance_valid(q):
			q.tenu_par = null
			var iq := q.get_instance_id(); var ip := p.get_instance_id()
			p.get_tree().create_timer(0.7).timeout.connect(func():
				if is_instance_id_valid(iq) and is_instance_id_valid(ip): for m in (instance_from_id(iq) as Perso).membres.values(): m.remove_collision_exception_with(instance_from_id(ip)))
	if prise: prise.queue_free(); prise = null
