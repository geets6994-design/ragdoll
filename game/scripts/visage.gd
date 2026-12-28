class_name Visage extends RefCounted
## Le visage : machoire suspendue qui suit la physique, paupieres, regard, grimaces, onde de choc sur la peau.
const TETE_BOUCHE := Vector3(0, 0.045, 0.085)
var p: Perso
var mailles := []            # [MeshInstance3D, {forme: indice}]
var mat: ShaderMaterial
var mat_cheveux: ShaderMaterial
var f := {}                  # valeur affichee de chaque forme
var ouv := 0.0               # machoire : ouverture, puis lateral
var ouv_v := 0.0
var lat := 0.0
var lat_v := 0.0
var pos_a := Vector3.INF
var vit_a := Vector3.ZERO
var clin := 0.0
var t_clin := 2.0
var regard := Vector2.ZERO
var regard_but := Vector2.ZERO
var t_regard := 0.0
var cible := Vector3.INF     # ce qu'il regarde, dans le monde
var enf := 0.0               # enfoncement de la peau
var enf_v := 0.0
var t_onde := 9.0
var onde_loc := Vector3.ZERO # dans le repere de l'os de la tete
var onde_dir := Vector3.ZERO
var ko := 0.0                # 1 : les yeux partent
var douleur := 0.0
var peur := 0.0
var souffle := 0.0
var mouille := 0.0
var t := 0.0

func installe(q: Perso) -> void:
	p = q; t = randf() * 9.0
	for m: MeshInstance3D in p.sk.find_children("*", "MeshInstance3D", true, false):
		var d := {}
		for i in m.get_blend_shape_count(): d[String((m.mesh as ArrayMesh).get_blend_shape_name(i))] = i
		if not d.is_empty(): mailles.append([m, d])

func forme(n: String, v: float) -> void:
	if absf(float(f.get(n, -1.0)) - v) < 0.004: return
	f[n] = v
	for m in mailles: if m[1].has(n): (m[0] as MeshInstance3D).set_blend_shape_value(m[1][n], v)

func tete() -> Transform3D: return p.sk.global_transform * p.sk.get_bone_global_pose(p.os_id["head"])

func choc(pt: Vector3, dir: Vector3, force: float) -> void:
	# force 0..1 : 0.3 une gifle, 1 un uppercut
	var T := tete()
	onde_loc = T.affine_inverse() * pt
	onde_dir = (T.basis.orthonormalized().inverse() * dir).normalized()
	t_onde = 0.0
	enf_v += 1.5 * force
	var m := (p.modele.global_basis.orthonormalized() if p.etat == Perso.E.DEBOUT else T.basis.orthonormalized() * (p.rg("head") as Transform3D).basis.orthonormalized().inverse()).inverse() * dir
	# de bas en haut elle claque puis rebondit ouverte ; de cote elle se deboite
	ouv_v += force * (24.0 if m.y < 0.4 else 34.0)
	ouv = maxf(ouv, 0.06)
	lat_v += (m.x * 52.0 + randf_range(-9.0, 9.0) + (14.0 * signf(randf() - 0.5) if absf(m.x) < 0.3 else 0.0)) * force
	douleur = maxf(douleur, 0.5 + force)
	clin = 0.35; t_clin = 0.03

func avance(dt: float) -> void:
	if mailles.is_empty(): return
	t += dt
	var T := tete()
	var reel := maxf(dt, 0.0005)
	# la machoire est une masse accrochee par un ressort : elle claque, balance, tremble
	var x := T * TETE_BOUCHE
	var acc := Vector3.ZERO
	if pos_a != Vector3.INF:
		var v := (x - pos_a) / reel
		if v.length() > 60.0: v = Vector3.ZERO
		acc = (v - vit_a) / reel; vit_a = v
	pos_a = x
	var R := T.basis.orthonormalized() * (p.rg("head") as Transform3D).basis.orthonormalized().inverse()
	acc = R.inverse() * acc.limit_length(260.0)
	var mou: float = clampf(ko, 0.0, 1.0) if not p.mort else 1.0
	var raide := lerpf(520.0, 95.0, mou)
	var frein := lerpf(30.0, 9.0, mou)
	var but_o := lerpf(0.0, 0.32, mou) + souffle * 0.14 * (0.5 + 0.5 * sin(t * 5.2)) + clampf(douleur, 0, 1) * 0.16 + peur * 0.65
	# tete a l'envers : la machoire tombe avec la pesanteur
	but_o += (R.inverse() * Vector3.DOWN).dot(Vector3(0, -0.3, 0.5)) * 0.14 * mou
	ouv_v += ((but_o - ouv) * raide - ouv_v * frein + acc.y * lerpf(0.35, 1.3, mou)) * reel
	ouv += ouv_v * reel
	if ouv < 0.0: ouv = 0.0; ouv_v = absf(ouv_v) * 0.25
	if ouv > 1.05: ouv = 1.05; ouv_v = -absf(ouv_v) * 0.2
	lat_v += (-lat * raide * 1.1 - lat_v * frein - acc.x * lerpf(0.25, 1.0, mou)) * reel
	lat = clampf(lat + lat_v * reel, -1.2, 1.2)
	forme("machoire", ouv); forme("machoire_g", maxf(0.0, lat)); forme("machoire_d", maxf(0.0, -lat))
	# peau : creux au point d'impact, puis onde
	enf_v += (-enf * 2600.0 - enf_v * 52.0) * minf(reel, 0.004)
	enf = clampf(enf + enf_v * reel, -0.01, 0.024)
	t_onde += reel
	if mat:
		var inv := p.sk.global_transform.affine_inverse()
		mat.set_shader_parameter("onde_p", inv * (T * onde_loc)); mat.set_shader_parameter("onde_d", (inv.basis * (T.basis.orthonormalized() * onde_dir)).normalized() if onde_dir != Vector3.ZERO else Vector3.ZERO)
		mat.set_shader_parameter("onde_f", enf); mat.set_shader_parameter("onde_t", t_onde)
		mat.set_shader_parameter("mouille", maxf(p.mouille, 0.35 if p.gravite() > 0.8 else 0.0))
		if mat_cheveux: mat_cheveux.set_shader_parameter("mouille", p.mouille)
	# yeux
	douleur = maxf(0.0, douleur - reel * 0.45)
	var fixe_douleur := 0.75 if p.douleur > 0.3 and not p.mort else 0.0
	if p.mort: ko = move_toward(ko, 1.0, reel * 1.4)
	elif p.sonne > 0.3: ko = move_toward(ko, 1.0, reel * 5.0)
	else: ko = move_toward(ko, 0.0, reel * 0.8)
	t_clin -= reel
	if t_clin < 0.0 and not p.mort:
		clin = 1.0; t_clin = randf_range(1.6, 5.0) if randf() > 0.15 else 0.22
	clin = move_toward(clin, 0.0, reel * (7.0 if t_onde > 0.4 else 2.2))
	var paup := maxf(clin, maxf(ko * (0.55 if p.mort else 0.82), maxf(fixe_douleur * 0.7, clampf(douleur, 0, 1) * 0.55)))
	forme("ferme", clampf(paup, 0.0, 1.0))
	peur = move_toward(peur, 0.9 if p.etat == Perso.E.CHUTE and p.t_air > 0.35 and p.vitesse().y < -4.0 and not p.mort and p.sonne <= 0.0 else 0.0, reel * 5.0)
	forme("ecarquille", clampf(peur, 0, 1) * (1.0 - clampf(paup, 0, 1)))
	forme("grimace", clampf(maxf(douleur, fixe_douleur) * (1.0 - mou * 0.8), 0.0, 1.0))
	forme("fronce", 0.55 if p.combat and p.combat.en_garde and douleur < 0.1 and not p.mort else 0.0)
	souffle = move_toward(souffle, 1.0 if p.vit > 3.0 or p.gravite() > 0.8 else 0.0, reel * 0.4)
	t_regard -= reel
	if t_regard < 0.0: t_regard = randf_range(0.5, 2.4); regard_but = Vector2(randf_range(-0.35, 0.35), randf_range(-0.12, 0.16))
	var but := regard_but
	if cible != Vector3.INF:
		var l := (R.inverse() * (cible - (T * Vector3(0, 0.09, 0.07)))).normalized()
		if l.z > 0.2: but = Vector2(clampf(asin(clampf(l.x, -1, 1)) / 0.38, -1, 1), clampf(asin(clampf(l.y, -1, 1)) / 0.38, -1, 1)) + regard_but * 0.15
	if p.mort: but = Vector2(0.12, 0.35)
	but = but.lerp(Vector2(but.x * 0.3, 1.25), ko if not p.mort else 0.0)
	regard = regard.lerp(but, 1.0 - exp(-reel * 22.0))
	forme("regard_g", maxf(0.0, regard.x)); forme("regard_d", maxf(0.0, -regard.x)); forme("regard_h", maxf(0.0, regard.y)); forme("regard_b", maxf(0.0, -regard.y))
