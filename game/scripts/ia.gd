class_name IA extends RefCounted
## Le cobaye (mode 0) encaisse et se releve ; l'adversaire (mode 1) riposte.
var p: Perso
var mode := 0
var cible: Perso
var t := 0.0
var attend := 1.0
var tourne := 1.0
var fache := false
var base := Vector3.ZERO
var t_mort := 0.0

func pense(dt: float) -> void:
	t += dt
	p.entree = Vector2.ZERO; p.courir = false
	if p.mort:
		t_mort += dt
		if t_mort > 9.0: t_mort = 0.0; p.revivre(base, p.cap)
		return
	if p.etat == Perso.E.CHUTE:
		if p.douleur > 0.4 and p.mal != "": return
		if p.peut_se_relever() and (p.gravite() < 0.4 and p.t_sol > 0.5 or p.immobile > (0.7 if mode == 1 else 1.4) ) and p.sonne <= 0.0: p.se_relever()
		return
	if p.etat != Perso.E.DEBOUT: return
	if p.casses.size() >= 6 and t > 12.0: p.soigner(); t = 0.0
	if mode == 0 or not is_instance_valid(cible): return
	if mode == 2: arme(dt); return
	var d := cible.centre() - p.global_position; d.y = 0
	var l := d.length()
	var u := d.normalized()
	var e := Vector3.ZERO
	attend -= dt
	if cible.mort or cible.etat != Perso.E.DEBOUT:
		# il laisse l'autre se relever
		if l < 2.4: e = -u * 0.7
	elif l > 1.9: e = u; p.courir = l > 4.5
	else:
		if randf() < dt * 0.5: tourne = -tourne
		e = Vector3.UP.cross(u) * tourne * 0.45 + u * clampf((l - 1.35) * 0.9, -0.6, 0.6)
		if attend <= 0.0 and not p.combat.occupe():
			attend = randf_range(0.7, 2.1) * (0.75 if fache else 1.0)
			p.combat.vise = ["head", "head", "spine_03", "", "thigh_l"].pick_random()
			if l < 1.1 and randf() < 0.12: p.combat.attrape(); attend = 1.1
			elif p.combat.porte_perso: p.combat.lance_perso()
			else: p.combat.frappe(["direct_g", "direct_g", "direct_d", "direct_d", "crochet", "crochet", "uppercut", "pied_bas", "pied_haut"].pick_random())
	if p.combat.porte_perso and attend <= 0.0: p.combat.lance_perso(); attend = 1.5
	p.entree = Vector2(e.x, e.z).limit_length(1.0)

func arme(dt: float) -> void:
	# garde ses distances, vise, tire ; s'il perd son pistolet il va le ramasser
	var d := cible.centre() - p.global_position; d.y = 0
	var l := d.length(); var u := d.normalized()
	var e := Vector3.ZERO
	var c := p.combat
	attend -= dt
	c.vise_arme = false
	if not c.arme():
		var o: Objet = null
		for x in p.get_parent().objets.get_children():
			if x is Objet and x.type == "pistolet" and not x.porte: o = x
		if o:
			var a := o.global_position - p.global_position; a.y = 0
			e = a.normalized()
			if a.length() < 0.8: c.prend_objet(o)
		else: mode = 1
	elif not cible.mort:
		if cible.etat == Perso.E.DEBOUT:
			var os_vise: String = zone if zone != "" else "spine_03"
			c.vise_arme = l < 16.0
			c.point_vise = cible.point(os_vise) + erreur
			if attend < 0.0 and l < 16.0:
				c.tire()
				if c.t_tir > 0.8:
					attend = randf_range(0.8, 2.0)
					zone = ["thigh_l", "thigh_r", "calf_l", "calf_r", "spine_02", "upperarm_l", "upperarm_r", "spine_03", "head"][[0, 1, 0, 1, 2, 3, 4, 5, 6, 7, 7, 4].pick_random()]
					erreur = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.05 + l * 0.022)
			e = u * clampf((l - 7.0) * 0.4, -0.8, 0.8) + Vector3.UP.cross(u) * 0.35 * tourne
			if randf() < dt * 0.4: tourne = -tourne
		else: attend = maxf(attend, 1.4)
	p.entree = Vector2(e.x, e.z).limit_length(1.0)
var zone := ""
var erreur := Vector3.ZERO
