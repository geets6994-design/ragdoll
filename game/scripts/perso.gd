class_name Perso extends CharacterBody3D
## Le personnage : marche en capture de mouvement, puis corps entierement physique.
signal blessure(texte: String)
signal mort_subite
signal etat_change
signal pv_change

enum E { DEBOUT, TREBUCHE, CHUTE, RELEVE }
const S2 := ["_l", "_r"]
# masses (kg) d'un adulte de 77 kg ; rayon de la capsule ; [os suivant] ou boite
const SEG := {
	"pelvis": [11.0, "", "pelvis"], "spine_02": [11.0, "pelvis", ""], "spine_03": [15.5, "spine_02", ""], "head": [5.5, "spine_03", ""],
	"upperarm": [2.1, "spine_03", "lowerarm", 0.046], "lowerarm": [1.3, "upperarm", "hand", 0.038], "hand": [0.55, "lowerarm", ""],
	"thigh": [8.4, "pelvis", "calf", 0.076], "calf": [3.7, "thigh", "foot", 0.054], "foot": [1.2, "calf", ""]}
# limites en degres : flexion avant/arriere, ecart exterieur/interieur, torsion
const LIM := {"spine_02": [35, 18, 18, 18, 18], "spine_03": [30, 14, 16, 16, 22], "head": [48, 48, 32, 32, 58],
	"upperarm": [125, 48, 78, 48, 65], "lowerarm": [138, 2, 3, 3, 75], "hand": [62, 62, 22, 22, 8],
	"thigh": [112, 22, 42, 18, 32], "calf": [3, 138, 2, 2, 12], "foot": [24, 46, 16, 16, 12]}
const COUPLE := {"spine_02": 260.0, "spine_03": 220.0, "head": 55.0, "upperarm": 75.0, "lowerarm": 48.0, "hand": 9.0, "thigh": 330.0, "calf": 190.0, "foot": 60.0}
# vitesse de choc (m/s) qui casse
const CASSE := {"hand": 7.0, "lowerarm": 6.6, "upperarm": 8.0, "foot": 9.0, "calf": 8.6, "thigh": 10.5, "spine_02": 12.0, "spine_03": 11.5, "pelvis": 12.5, "head": 7.4}
const NOMS := {"hand": "Poignet", "lowerarm": "Avant-bras", "upperarm": "Bras", "foot": "Cheville", "calf": "Tibia", "thigh": "Fémur",
	"spine_02": "Colonne", "spine_03": "Côtes", "pelvis": "Bassin", "head": "Crâne"}

# inertie propre (kg.m2) : en travers du membre, dans l'axe
const INERT := {"thigh": [0.17, 0.06], "calf": [0.075, 0.022], "foot": [0.012, 0.008], "upperarm": [0.03, 0.011], "lowerarm": [0.018, 0.007], "hand": [0.004, 0.003]}

var etat := E.DEBOUT
var modele: Node3D
var sk: Skeleton3D
var anims := {}
var pistes := {}
var decal_course := 0.0
var os_id := {}
var suivis: Array[String] = []       # os animes, parents d'abord
var pose := {}                       # rotations locales voulues
var bassin := Vector3.ZERO
var phase := 0.0
var t_repos := 0.0
var vit := 0.0
var cap := 0.0
var rampe_anim := Vector2.ZERO
var membres := {}
var joints := {}
var infos_j := {}
var casses := {}
var mort := false
var degats := 0.0
var force_musc := {}
var t_etat := 0.0
var t_sol := -1.0
var t_air := 0.0
var choc_fort := false
var dir_chute := Vector3.FORWARD
var tr_vit := 1.0
var tr_duree := 1.0
var tr_pied := "_l"
var tr_h := 0.9
var rel_anim := ""
var rel_t := 0.0
var rel_de := {}
var rel_de_bassin := Vector3.ZERO
var sang: Sang
var entree := Vector2.ZERO
var courir := false
var immobile := 0.0
var os_monde := {}                   # pose precedente, pour les vitesses de depart
var vit_os := {}
var graine := 0.0
var dernier_pas := 0.0
var repos_rel := {}
var monde_y := 0.0
var h_chute := 0.0
var y_max := 0.0
var dbg := {}
var qui := "perso"
var joueur := true
var vivant_ia: IA
var combat: Combat
var pv := 100.0
var solidite := {}                   # tiree a chaque chute : un meme choc ne casse pas toujours
var pli := {}                        # os casses au milieu : rotation visible
var balles := {}                     # zones touchees par balle
var mal := ""                        # l'endroit qu'il tient
var douleur := 0.0
var t_sang := 0.0
var os_sortis: Array[Node3D] = []
var sonne := 0.0                     # assomme : les muscles ne repondent plus
var secousse := Vector3.ZERO         # recul du buste quand il encaisse sans tomber
var secousse_v := Vector3.ZERO
var pendule := {"_l": [Vector2.ZERO, Vector2.ZERO], "_r": [Vector2.ZERO, Vector2.ZERO]}
var v_prec := Vector3.ZERO
var pied_h := {"_l": 0.0, "_r": 0.0}
var regard := 0.0
var penche := Vector2.ZERO
var pilote: Object                   # parachute : commande le corps en l'air
var tenu_par: Perso
var rel_a := Vector3.ZERO
var rel_b := Vector3.ZERO
var _rg := {}
var _rq := {}
var _loc := {}
var vent := Vector3.ZERO
var vent_lisse := Vector3.ZERO
var mat_habits: ShaderMaterial
const DECOR := 1 | 32

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 16
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(52)
	var cs := CollisionShape3D.new()
	var cap3 := CapsuleShape3D.new()
	cap3.radius = 0.27; cap3.height = 1.78
	cs.shape = cap3; cs.position.y = 0.90; cs.name = "Capsule"
	add_child(cs)
	modele = load("res://assets/%s.glb" % qui).instantiate()
	add_child(modele)
	sk = modele.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ap.get_animation_list():
		var a := ap.get_animation(n)
		anims[String(n)] = a
		var d := {}
		for i in a.get_track_count():
			var o := String(a.track_get_path(i).get_concatenated_subnames())
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D: d[o] = i
			elif a.track_get_type(i) == Animation.TYPE_POSITION_3D and o == "pelvis": d["*"] = i
		pistes[String(n)] = d
	ap.queue_free()
	for i in sk.get_bone_count(): os_id[sk.get_bone_name(i)] = i
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head"] or n.rstrip("lr").trim_suffix("_") in ["clavicle", "upperarm", "upperarmb", "lowerarm", "lowerarmb", "hand", "thigh", "thighb", "calf", "calfb", "foot", "ball"]: suivis.append(n)
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		_rg[n] = sk.get_bone_global_rest(i); _rq[n] = _rg[n].basis.get_rotation_quaternion(); _loc[n] = sk.get_bone_rest(i).origin
	habille()
	doigts()
	cale_phases()
	cree_corps()
	combat = Combat.new(); combat.p = self
	add_to_group("persos")
	echantillonne(0.0)
	applique_pose()

func habille() -> void:
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		m.layers = 2
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.lod_bias = 2.0
		for s in m.mesh.get_surface_count():
			var x: StandardMaterial3D = m.mesh.surface_get_material(s).duplicate()
			x.metallic = 0.0
			x.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match String(m.name).get_slice(".", 0):
				"corps":
					x.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					x.roughness = 0.52; x.metallic_specular = 0.42
					x.subsurf_scatter_enabled = true; x.subsurf_scatter_strength = 0.16; x.subsurf_scatter_skin_mode = true
				"cheveux":
					x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; x.alpha_scissor_threshold = 0.42
					x.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					x.cull_mode = BaseMaterial3D.CULL_DISABLED; x.roughness = 0.6
				"cils", "sourcils":
					x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; x.roughness = 0.9
				"yeux":
					x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS; x.roughness = 0.06
				"habits":
					if qui == "perso": mat_habits = ShaderMaterial.new()
					x.roughness = 0.93; x.metallic_specular = 0.25; x.albedo_color = Color(0.86, 0.87, 0.9)
					x.cull_mode = BaseMaterial3D.CULL_DISABLED
				"chaussures": x.roughness = 0.75
			if String(m.name).begins_with("habits") and mat_habits:
				mat_habits.shader = load("res://scripts/tissu.gdshader")
				mat_habits.set_shader_parameter("couleur", x.albedo_texture); mat_habits.set_shader_parameter("relief", x.normal_texture); mat_habits.set_shader_parameter("teinte", x.albedo_color)
				m.set_surface_override_material(s, mat_habits)
				m.extra_cull_margin = 0.4
				continue
			m.set_surface_override_material(s, x)

# fermeture de chaque main : 0 a plat, 0.35 detendue, 1 poing serre
var poing := {"_l": 0.35, "_r": 0.35}
var poing_act := {"_l": -1.0, "_r": -1.0}
var axes_doigts := {}

func doigts() -> void:
	for s in S2:
		var idx := sk.get_bone_global_rest(os_id["index_01" + s]).origin
		var pet := sk.get_bone_global_rest(os_id["pinky_01" + s]).origin
		var mil := sk.get_bone_global_rest(os_id["middle_01" + s]).origin
		var pg := sk.get_bone_global_rest(os_id["hand" + s]).origin
		var travers := (pet - idx).normalized()
		var long := (mil - pg).normalized()
		var paume := travers.cross(long).normalized()     # vers l'interieur de la main
		if s == "_r": paume = -paume
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			for k in 3:
				var i: int = os_id["%s_0%d%s" % [f, k + 1, s]]
				var g := sk.get_bone_global_rest(i).basis.orthonormalized()
				var d := g.y
				var ax := d.cross(paume).normalized()   # plier = amener le doigt vers la paume
				var serre := 0.0
				if k == 0: serre = {"index": 1.0, "middle": 0.0, "ring": -0.7, "pinky": -1.6}.get(f, 0.0)
				axes_doigts[i] = [f, k, (g.inverse() * ax).normalized(), (g.inverse() * paume).normalized(), serre * (1.0 if s == "_l" else -1.0), sk.get_bone_rest(i).basis.get_rotation_quaternion(), s]
	maj_doigts(1.0)

func maj_doigts(k: float) -> void:
	for s in S2:
		var v: float = lerpf(poing_act[s], poing[s], k) if poing_act[s] >= 0 else poing[s]
		if absf(v - poing_act[s]) < 0.004: continue
		poing_act[s] = v
		for i in axes_doigts:
			var a: Array = axes_doigts[i]
			if a[6] != s: continue
			var ang := 0.0
			if a[0] == "thumb": ang = [0.12, 0.35, 0.55][a[1]] * (0.35 + v)
			else:
				var r: float = {"index": 0.82, "middle": 1.0, "ring": 1.08, "pinky": 1.12}[a[0]]
				ang = [1.25, 1.55, 1.0][a[1]] * v * r if v > 0.6 else [0.55, 0.85, 0.6][a[1]] * v * 1.9 * r
			var q := Quaternion(a[2], ang)
			if a[4] != 0.0: q = Quaternion(a[3], a[4] * 0.07) * q
			sk.set_bone_pose_rotation(i, a[5] * q)

# ------------------------------------------------------------------ animation
func lit(n: String, t: float) -> Dictionary:
	var a: Animation = anims[n]
	var d := {}
	t = fposmod(t, a.length) if n in ["repos", "marche", "course", "garde", "boite_l", "boite_r", "rampe"] else clampf(t, 0, a.length)
	for o in suivis:
		if pistes[n].has(o): d[o] = a.rotation_track_interpolate(pistes[n][o], t)
		else: d[o] = sk.get_bone_rest(os_id[o]).basis.get_rotation_quaternion()
	d["*"] = a.position_track_interpolate(pistes[n]["*"], t)
	return d

func melange(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if k <= 0.0: return a
	if k >= 1.0: return b
	var d := {}
	for o in suivis: d[o] = (a[o] as Quaternion).slerp(b[o], k)
	d["*"] = (a["*"] as Vector3).lerp(b["*"], k)
	return d

func cale_phases() -> void:
	# aligne la course sur la marche : meme instant pour la cuisse gauche la plus en avant
	var f := func(n: String) -> float:
		var best := -9.0
		var bt := 0.0
		for i in 48:
			var t := i / 48.0
			var p := lit(n, t * anims[n].length)
			var g := sk.get_bone_global_rest(0).basis.get_rotation_quaternion()
			var q: Quaternion = g * p["pelvis"] * p["thigh_l"]
			var z := (q * Vector3.UP).z
			if z > best: best = z; bt = t
		return bt
	decal_course = f.call("course") - f.call("marche")

func jambe_cassee() -> String:
	var g := 0; var d := 0      # membres touches de chaque cote
	for n in casses.keys() + balles.keys():
		if n.begins_with("thigh") or n.begins_with("calf") or n.begins_with("foot"):
			if n.ends_with("_l"): g += 1
			else: d += 1
	if casses.has("spine_02") or casses.has("pelvis") or g > 0 and d > 0: return "2"
	return "_l" if g > 0 else "_r" if d > 0 else ""

func vitesse_max() -> float:
	var j := jambe_cassee()
	if j == "2": return 0.42 if courir else 0.26
	if j != "": return 1.25 if courir else 0.8
	if combat.porte_perso: return 1.2
	if combat.en_garde: return 2.6 if courir else 1.5
	return 4.6 if courir else 1.75

func echantillonne(dt: float) -> void:
	t_repos += dt
	var v := vit
	var j := jambe_cassee()
	var r: Dictionary
	if j == "2":
		# les deux jambes : il rampe
		phase = fposmod(phase + v * dt / 0.42, 1.0)
		pose = lit("rampe", phase * anims["rampe"].length)
	elif j != "":
		var b := "boite" + j
		phase = fposmod(phase + maxf(v, 0.0) * dt / (0.79 * anims[b].length), 1.0)
		r = melange(lit("repos", t_repos), lit(b, 0.0), 0.55)
		pose = melange(r, lit(b, phase * anims[b].length), clampf(v / 0.5, 0, 1))
	else:
		r = lit("garde", t_repos) if combat.en_garde else lit("repos", t_repos)
		if combat.k_garde > 0.0 and combat.k_garde < 1.0: r = melange(lit("repos", t_repos), lit("garde", t_repos), combat.k_garde)
		if v > 0.05:
			var foulee: float = lerpf(1.71 * anims["marche"].length, 4.28 * anims["course"].length, clampf((v - 1.71) / 2.57, 0, 1))
			foulee = maxf(foulee * lerpf(0.62, 1.0, clampf(v / 1.71, 0, 1)), 0.6)
			var av := phase
			phase = fposmod(phase + v * dt / foulee * combat.sens_marche, 1.0)
			var m := lit("marche", phase * anims["marche"].length)
			if v > 1.9: m = melange(m, lit("course", (phase + decal_course) * anims["course"].length), smoothstep(1.9, 3.6, v))
			var k := smoothstep(0.0, 1.0, clampf(v / 1.0, 0, 1))
			var av_pose := r
			pose = melange(r, m, k)
			if combat.k_garde > 0.0:
				for o in ["spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
					pose[o] = (pose[o] as Quaternion).slerp(av_pose[o], combat.k_garde)
			if (av < 0.12 and phase >= 0.12) or (av < 0.62 and phase >= 0.62):
				Sons.joue("pas", global_position, 0.12 + v * 0.06)
		else: pose = r
	bassin = pose["*"]

# ------------------------------------------------------------------ retouches de pose (repere du squelette)
func glob_pose(bout: String) -> Dictionary:
	# rotations et positions globales le long de la chaine qui mene a "bout"
	var ch: Array[String] = []
	var i: int = os_id[bout]
	while i >= 0:
		ch.push_front(sk.get_bone_name(i)); i = sk.get_bone_parent(i)
	var g := {}
	var q := Quaternion.IDENTITY
	var x := Vector3.ZERO
	for o in ch:
		var l: Quaternion = pose[o] if pose.has(o) else sk.get_bone_rest(os_id[o]).basis.get_rotation_quaternion()
		x += q * (bassin if o == "pelvis" else _loc[o] as Vector3)
		q = q * l
		g[o] = [q, x]
	return g

func tourne_os(o: String, r: Quaternion) -> void:
	# ajoute une rotation exprimee dans le repere du modele (x gauche, y haut, z avant)
	var pa := sk.get_bone_name(sk.get_bone_parent(os_id[o]))
	var gp: Quaternion = glob_pose(pa)[pa][0]
	pose[o] = gp.inverse() * r * gp * (pose[o] as Quaternion)

func vers(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized(); b = b.normalized()
	var d := a.dot(b)
	if d > 0.99999: return Quaternion.IDENTITY
	if d < -0.9999: return Quaternion(a.cross(Vector3(0.31, 0.7, 0.2)).normalized(), PI)
	return Quaternion(a, b)

func ik(h: String, m: String, b: String, but: Vector3, w: float) -> void:
	# deux os (bras ou jambe) : "but" dans le repere du squelette
	if w <= 0.01: return
	var g := glob_pose(b)
	var pa: Vector3 = g[h][1]; var pb: Vector3 = g[m][1]; var pc: Vector3 = g[b][1]
	var u1 := pb - pa; var u2 := pc - pb
	var l1 := u1.length(); var l2 := u2.length()
	var d := clampf((but - pa).length(), absf(l1 - l2) + 0.03, l1 + l2 - 0.004)
	var dir := (but - pa).normalized()
	var n := u1.cross(u2)
	if n.length() < 0.0008: n = Vector3.RIGHT if h.begins_with("thigh") else Vector3.LEFT
	n = vers(pc - pa, dir) * n.normalized()
	var A := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var v1 := dir.rotated(n.normalized(), -A)
	var v2 := (pa + dir * d - (pa + v1 * l1)).normalized()
	var qa := vers(u1, v1)
	var ga: Quaternion = qa * (g[h][0] as Quaternion)
	var gb: Quaternion = vers(qa * u2, v2) * qa * (g[m][0] as Quaternion)
	var ph := sk.get_bone_name(sk.get_bone_parent(os_id[h]))
	var la: Quaternion = (g[ph][0] as Quaternion).inverse() * ga
	var lb := ga.inverse() * gb
	var lc: Quaternion = gb.inverse() * (g[b][0] as Quaternion)
	pose[h] = (pose[h] as Quaternion).slerp(la, w); pose[m] = (pose[m] as Quaternion).slerp(lb, w); if h.begins_with("thigh"): pose[b] = (pose[b] as Quaternion).slerp(lc, w)

func oriente_main(s: String, doigts_: Vector3, pouce: Vector3, w: float) -> void:
	# doigts et pouce donnes dans le monde ; la paume suit
	if w <= 0.01: return
	var inv := sk.global_basis.inverse()
	var f := (inv * doigts_).normalized(); var t := (inv * pouce).normalized()
	t = (t - f * t.dot(f)).normalized()
	var o := rg("hand" + s).origin
	var f0 := (rg("middle_01" + s).origin - o).normalized()
	var t0 := rg("index_01" + s).origin - rg("pinky_01" + s).origin
	t0 = (t0 - f0 * t0.dot(f0)).normalized()
	var R := Basis(f, t, f.cross(t)) * Basis(f0, t0, f0.cross(t0)).inverse()
	var pa := sk.get_bone_name(sk.get_bone_parent(os_id["hand" + s]))
	var gp: Quaternion = glob_pose(pa)[pa][0]
	var l: Quaternion = gp.inverse() * (R.orthonormalized().get_rotation_quaternion() * _rq["hand" + s])
	pose["hand" + s] = (pose["hand" + s] as Quaternion).slerp(l, w)

func finitions(dt: float) -> void:
	# elan : il se penche quand il accelere et dans les virages
	var a := (velocity - v_prec) / maxf(dt, 0.001); v_prec = velocity
	var loc := Basis(Vector3.UP, -cap) * a
	penche = penche.lerp(Vector2(clampf(loc.z * 0.018, -0.16, 0.14), clampf(-loc.x * 0.016, -0.12, 0.12)), 1.0 - exp(-dt * 5.0))
	if penche.length() > 0.004 and jambe_cassee() == "":
		tourne_os("spine_01", Quaternion(Vector3.RIGHT, penche.x) * Quaternion(Vector3.BACK, penche.y))
	# coup encaisse sans tomber : le buste et la tete partent puis reviennent
	secousse_v += (-secousse * 130.0 - secousse_v * 13.0) * dt
	secousse += secousse_v * dt
	if secousse.length() > 0.01:
		var ax := Vector3.UP.cross(Basis(Vector3.UP, -cap) * secousse)
		var an := minf(ax.length(), 0.9)
		if an > 0.005:
			ax = ax.normalized()
			tourne_os("spine_02", Quaternion(ax, an * 0.45)); tourne_os("neck_01", Quaternion(ax, an * 0.8))
	bras_ballants(dt, loc)
	pieds_au_sol(dt)
	tient_plaie(1.0 if jambe_cassee() != "2" else 0.0)
	if not balles.is_empty() and Reglages.gore >= 2 and vit > 0.2:
		t_sang += vit * dt
		if t_sang > (1.1 if Reglages.gore == 2 else 0.5):
			t_sang = 0.0
			sang.tache(global_position + Vector3(randf_range(-0.12, 0.12), 0.02, randf_range(-0.12, 0.12)), Vector3.UP, randf_range(0.04, 0.1))

var attaches := {}
func attache(o: String) -> BoneAttachment3D:
	# le sang suit le corps, debout comme au sol
	if not attaches.has(o):
		var a := BoneAttachment3D.new(); a.bone_name = o; sk.add_child(a); attaches[o] = a
		a.global_transform = sk.global_transform * sk.get_bone_global_pose(os_id[o])
	return attaches[o]

func main_libre(z: String) -> String:
	# la main du meme cote, sinon l'autre ; jamais un bras casse ni celui qui tient l'arme
	for q in (["_l", "_r"] if z.ends_with("_l") else ["_r", "_l"]):
		if z.contains("arm") and z.ends_with(q) or z.begins_with("hand") and z.ends_with(q): continue
		if casses.has("upperarm" + q) or casses.has("lowerarm" + q) or balles.has("upperarm" + q): continue
		if q == "_r" and combat.porte_objet: continue
		return q
	return ""

func tient_plaie(w: float) -> void:
	if mal == "" or w <= 0.0 or not (balles.has(mal) or casses.has(mal)) or combat.coup != "" or combat.porte_perso: return
	if combat.porte_objet and not combat.porte_objet.type in ["pistolet", "batte"]: return
	if mal.begins_with("hand") or mal.begins_with("foot"): return
	var q := main_libre(mal)
	if q == "": return
	var g := glob_pose(mal)
	var b: Quaternion = g[mal][0]
	var x: Vector3 = g[mal][1]
	var dev := 0.10 if mal.begins_with("thigh") else 0.07 if mal.begins_with("calf") else 0.05 if mal.contains("arm") else 0.14
	var but := x + b * Vector3(0, 0.2 if mal.begins_with("thigh") else 0.1, 0) if not mal in ["spine_02", "spine_03", "pelvis"] else x
	# devant la blessure, legerement sur l'exterieur
	but += Vector3((0.05 if mal.ends_with("_l") else -0.05 if mal.ends_with("_r") else 0.0), 0.0, dev)
	if mal.begins_with("calf"): but = but.lerp(glob_pose("thigh" + mal.right(2))["thigh" + mal.right(2)][1], 0.45)
	ik("upperarm" + q, "lowerarm" + q, "hand" + q, but, w * 0.92)
	poing[q] = 0.5

func gravite() -> float: return casses.size() * 0.9 + balles.size() * 1.2 + (100.0 - pv) / 70.0 + degats / 35.0

func balle(z: String, pt: Vector3, dir: Vector3, de: Perso) -> void:
	if etat == E.RELEVE: fige(false); lance_corps(); etat = E.CHUTE
	Sons.joue("balle", pt, 0.9); Sons.joue("chair", pt, 0.7)
	if vivant_ia: vivant_ia.fache = true
	balles[z] = true; mal = z; douleur = randf_range(4.5, 7.0)
	var tete := z == "head"
	var tronc := z in ["spine_02", "spine_03", "pelvis"]
	var jambe := z.begins_with("thigh") or z.begins_with("calf") or z.begins_with("foot")
	if Reglages.gore >= 2:
		sang.gouttes(pt, (dir + Vector3.UP * 0.2).normalized(), 5.0)
		sang.tache(pt, -dir, 0.13 if Reglages.gore == 2 else 0.22, attache(z)); suinte(z)
	if not Reglages.invincible: pv = maxf(0.0, pv - (100.0 if tete else 42.0 if tronc else 16.0) * (0.6 if joueur and not tete else 1.0))
	pv_change.emit()
	var debout := etat == E.DEBOUT
	if tete and not Reglages.invincible or pv <= 0.0 and tronc and not Reglages.invincible:
		mort = true; mort_subite.emit()
	elif randf() < 0.9: Sons.joue("douleur", centre(), 0.8)
	if randf() < 0.35 and not tete and not tronc: fracture(z, pt)
	var tombe := 1.0 if jambe or tete or mort else 0.85 if tronc else 0.28
	if debout and randf() < tombe:
		combat.lache()
		lance_corps()
		var v := Vector3(velocity.x, 0, velocity.z)
		dir_chute = v.normalized() if v.length() > 1.0 else dir if tete or tronc else avant().rotated(Vector3.UP, randf_range(-0.6, 0.6))
		etat = E.CHUTE
		sonne = 9.0 if tete else 0.12
		membres[z].linear_velocity += dir * (3.6 if jambe else 2.6)
		membres["spine_03"].linear_velocity += dir_chute * (0.9 if jambe else 0.3)
		if jambe: membres["pelvis"].linear_velocity += Vector3.DOWN * 0.4
		blessure.emit("Balle : " + String(Combat.ZONES.get(z, NOMS.get(z.trim_suffix("_l").trim_suffix("_r"), z))).to_lower())
	else:
		blessure.emit("Balle : " + String(Combat.ZONES.get(z, z)).to_lower())
		if debout:
			secousse_v += dir * 8.0
			if z.contains("arm") and z.ends_with("_r"): combat.lache()
		else: membres[z].linear_velocity += dir * 3.0
	etat_change.emit()

func suinte(z: String) -> void:
	# la tache s'etend sur le tissu
	var d: Decal = sang.taches.back() if not sang.taches.is_empty() else null
	if not d: return
	var t: float = 0.24 if Reglages.gore == 2 else 0.42
	if z.contains("arm") or z.begins_with("calf"): t *= 0.7
	var tw := d.create_tween()
	tw.tween_property(d, "size", Vector3(t, 0.3, t), 9.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

func souffre(dt: float) -> void:
	# au sol : recroqueville sur la blessure, il la serre a deux mains et roule d'un cote a l'autre
	var actif := clampf(douleur, 0.0, 1.0)
	var k := 0.35 + 0.4 * actif
	var x := t_sol * 2.1 + graine
	var cote := "_l" if mal.ends_with("_l") else "_r"
	var jb := mal.begins_with("thigh") or mal.begins_with("calf") or mal.begins_with("foot")
	for n in joints:
		var b: String = infos_j[n].b
		var but := 0.0
		match b:
			"thigh": but = (-1.35 if n.ends_with(cote) else -0.55 + 0.35 * sin(x * 1.3)) if jb else -0.85
			"calf": but = (1.45 if n.ends_with(cote) else 0.9 + 0.4 * sin(x * 1.3 + 1.0)) if jb else 1.2
			"spine_02": but = 0.42
			"spine_03": but = 0.38
			"head": but = 0.4 + 0.2 * sin(x * 1.7)
			"lowerarm": but = -1.1
			"upperarm": but = -0.7
			"foot": but = 0.2
		muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, but)), 8.0 if not b.contains("arm") else 5.0, k * (0.6 if not b.contains("arm") else 0.12), dt)
	var plaie: Membre = membres[mal]
	var pt := plaie.global_position
	for s in S2:
		if casses.has("upperarm" + s) or casses.has("lowerarm" + s) or mal.ends_with(s) and (mal.contains("arm") or mal.begins_with("hand")): continue
		var h: Membre = membres["hand" + s]
		var d := pt - h.global_position
		if d.length() < 0.09: d = Vector3.ZERO
		var f := (d * 260.0 - (h.linear_velocity - plaie.linear_velocity) * 14.0).limit_length(75.0) * k
		h.apply_central_force(f); plaie.apply_central_force(-f)
		poing[s] = 0.55
	# roulis autour de l'axe du corps
	var ax: Vector3 = (membres["spine_03"].global_position - membres["pelvis"].global_position).normalized()
	var tq := ax * sin(x) * 46.0 * actif
	for n in ["pelvis", "spine_02", "spine_03"]: membres[n].apply_torque(tq * 0.4)
	if actif > 0.5 and randf() < dt * 0.45: Sons.joue("douleur", centre(), 0.55)

func bras_ballants(dt: float, acc: Vector3) -> void:
	for s in S2:
		var haut: bool = casses.has("upperarm" + s)
		if not haut and not casses.has("lowerarm" + s): continue
		var e: Array = pendule[s]
		var ang: Vector2 = e[0]; var va: Vector2 = e[1]
		va += (-ang * 26.0 - va * 2.2 + Vector2(-acc.z, -acc.x) * 0.9 + Vector2(sin(phase * TAU * 2.0), cos(phase * TAU)) * vit * 3.0) * dt
		ang += va * dt
		ang = ang.limit_length(0.9)
		pendule[s] = [ang, va]
		var sg := 1.0 if s == "_l" else -1.0
		if haut:
			var g := glob_pose("lowerarm" + s)
			var u: Vector3 = (g["lowerarm" + s][1] - g["upperarm" + s][1]).normalized()
			var d := Vector3(sg * 0.14 + ang.y * 0.5, -1.0, ang.x * 0.6).normalized()
			tourne_os("upperarm" + s, vers(u, d))
		var g2 := glob_pose("hand" + s)
		var u2: Vector3 = (g2["hand" + s][1] - g2["lowerarm" + s][1]).normalized()
		var d2 := Vector3(sg * 0.05 + ang.y, -1.0, 0.12 + ang.x).normalized()
		tourne_os("lowerarm" + s, vers(u2, d2))
		poing[s] = 0.22

func pieds_au_sol(dt: float) -> void:
	# marches et pentes : chaque pied se pose vraiment dessus
	if not is_on_floor() or jambe_cassee() == "2" or not joueur and global_position.distance_to(get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else global_position) > 12.0: return
	var e := get_world_3d().direct_space_state
	var base := sk.global_transform
	var mini := 0.0
	var g := {}
	for s in S2:
		g[s] = glob_pose("foot" + s)["foot" + s][1]
		var w: Vector3 = base * (g[s] as Vector3)
		var q := PhysicsRayQueryParameters3D.create(Vector3(w.x, global_position.y + 0.45, w.z), Vector3(w.x, global_position.y - 0.45, w.z), DECOR)
		var r := e.intersect_ray(q)
		var h := 0.0
		if r and r.normal.y > 0.5: h = clampf(r.position.y - global_position.y, -0.3, 0.32)
		pied_h[s] = lerpf(pied_h[s], h, 1.0 - exp(-dt * 16.0))
		mini = minf(mini, pied_h[s])
	if absf(pied_h["_l"]) < 0.012 and absf(pied_h["_r"]) < 0.012: return
	bassin += sk.get_bone_global_rest(0).basis.inverse() * Vector3(0, mini, 0)
	for s in S2: ik("thigh" + s, "calf" + s, "foot" + s, (g[s] as Vector3) + Vector3(0, pied_h[s], 0), 1.0)

func applique_pose() -> void:
	for o in suivis: sk.set_bone_pose_rotation(os_id[o], pose[o])
	for o in pli: sk.set_bone_pose_rotation(os_id[o], Quaternion.IDENTITY.slerp(pli[o], 0.45 if o.begins_with("thigh") or o.begins_with("calf") else 1.0))
	sk.set_bone_pose_position(os_id["pelvis"], bassin)

# ------------------------------------------------------------------ corps physique
func rg(o: String) -> Transform3D: return _rg[o]

func cree_corps() -> void:
	var racine := Node3D.new()
	racine.name = "Corps"
	racine.top_level = true
	add_child(racine)
	for b in SEG:
		var paire: bool = not b in ["pelvis", "spine_02", "spine_03", "head"]
		for s in (S2 if paire else [""]):
			var n: String = b + s
			var m := Membre.new()
			m.nom = n; m.os = os_id[n]; m.name = n
			m.mass = SEG[b][0]
			var g := rg(n)
			var c := CollisionShape3D.new()
			var centre := g.origin       # repere modele
			var base := Basis()
			match b:
				"pelvis":
					c.shape = boite(Vector3(0.31, 0.19, 0.2)); centre = (rg("thigh_l").origin + rg("thigh_r").origin) * 0.5 + Vector3(0, 0.045, -0.012)
				"spine_02":
					c.shape = boite(Vector3(0.27, 0.2, 0.19)); centre = Vector3(0, (rg("spine_02").origin.y + rg("spine_03").origin.y) * 0.5 - 0.02, rg("spine_02").origin.z + 0.02)
				"spine_03":
					c.shape = boite(Vector3(0.33, 0.27, 0.22)); centre = Vector3(0, rg("upperarm_l").origin.y - 0.085, rg("spine_03").origin.z + 0.015)
				"head":
					var q := CapsuleShape3D.new(); q.radius = 0.088; q.height = 0.245
					c.shape = q; centre = rg("head").origin + Vector3(0, 0.085, 0.025)
				"hand":
					var l := (rg("middle_01" + s).origin - g.origin).normalized()
					c.shape = boite(Vector3(0.075, 0.16, 0.032)); base = repere(l); centre = g.origin + l * 0.085
				"foot":
					var bout := rg("ball" + s).origin
					c.shape = boite(Vector3(0.09, 0.075, 0.27)); centre = Vector3((bout.x + g.origin.x) * 0.5, 0.041, lerpf(g.origin.z, bout.z, 0.55))
					base = Basis(Vector3.UP, atan2(bout.x - g.origin.x, bout.z - g.origin.z))
				_:
					var f := rg(SEG[b][2] + s).origin
					var l := f - g.origin
					var q := CapsuleShape3D.new(); q.radius = SEG[b][3]; q.height = l.length() + q.radius * (0.7 if b != "calf" else 0.4)
					c.shape = q; base = repere(l.normalized()); centre = (g.origin + f) * 0.5
			var t := Transform3D(g.basis.orthonormalized(), centre)
			m.vers_os = t.affine_inverse() * g
			c.transform = Transform3D(t.basis.inverse() * base, Vector3.ZERO)
			m.add_child(c)
			m.collision_layer = 8
			m.collision_mask = 47
			m.contact_monitor = true
			m.max_contacts_reported = 6
			m.continuous_cd = true
			m.can_sleep = false
			m.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
			m.angular_damp = 0.25
			m.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
			m.linear_damp = 0.05
			var pm := PhysicsMaterial.new()
			pm.friction = 0.75 if b != "foot" else 0.95
			pm.bounce = 0.03
			m.physics_material_override = pm
			m.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			m.set_meta("ip", INERT[b][0] if INERT.has(b) else 0.12 if b != "head" else 0.03)
			if INERT.has(b): m.inertia = Vector3(INERT[b][0], INERT[b][1], INERT[b][0])
			racine.add_child(m)
			m.transform = t
			m.choc.connect(sur_choc)
			membres[n] = m
	# articulations, posees dans la pose de reference
	for n in membres:
		var b: String = n.trim_suffix("_l").trim_suffix("_r") if n != "pelvis" else n
		var pa: String = SEG[b][1]
		if pa == "": continue
		if not pa in ["pelvis", "spine_02", "spine_03"]: pa += n.right(2)
		var m: Membre = membres[n]
		m.parent = membres[pa]
		var piv := rg(n).origin
		if b == "spine_02": piv = rg("spine_01").origin
		if b == "head": piv = rg("neck_01").origin
		var j := Generic6DOFJoint3D.new()
		var lat := Vector3.RIGHT
		var l := (m.position - piv).normalized()
		if b in ["pelvis", "spine_02", "spine_03", "head"]: l = Vector3.UP
		elif b == "foot": l = Vector3.DOWN
		elif b == "hand": l = (rg("middle_01" + n.right(2)).origin - rg(n).origin).normalized()
		else: l = (rg(SEG[b][2] + n.right(2)).origin - piv).normalized()
		var z := (lat - l * l.dot(lat)).normalized()
		var bas := Basis(l, z.cross(l), z)
		j.transform = Transform3D(bas, piv)
		racine.add_child(j)
		j.node_a = j.get_path_to(m.parent)
		j.node_b = j.get_path_to(m)
		j.exclude_nodes_from_collision = true
		joints[n] = j
		regle_limites(n, 0.0)
		var q0 := m.parent.basis.get_rotation_quaternion().inverse() * m.basis.get_rotation_quaternion()
		infos_j[n] = {"b": b, "piv": piv, "q0": q0, "I": 1.0, "bas": bas, "l_loc": m.basis.inverse() * l}
		repos_rel[n] = q0
	for n in joints:
		infos_j[n].I = inertie(n)
		infos_j[n].piv_loc = (membres[n] as Membre).transform.affine_inverse() * (infos_j[n].piv as Vector3)
		var ch := [membres[n]]
		if true:
			for k in membres:
				var x: Membre = membres[k].parent
				while x:
					if x.nom == n: ch.append(membres[k])
					x = x.parent
		infos_j[n].chaine = ch
		var so := []
		match infos_j[n].b:
			"spine_02": so = ["pelvis", "thigh_l", "thigh_r"]
			"spine_03": so = ["spine_02", "pelvis", "thigh_l", "thigh_r"]
			"thigh", "upperarm", "head": so = ["pelvis", "spine_02", "spine_03"]
			_: so = [membres[n].parent.nom]
		infos_j[n].socle = so.map(func(k): return membres[k])
		infos_j[n].It = INERT[infos_j[n].b][1] * 1.6 if INERT.has(infos_j[n].b) else infos_j[n].I * 0.3
	for a in membres.values():
		for b in membres.values():
			if a != b and a.position.distance_to(b.position) < 0.34: a.add_collision_exception_with(b)
	fige(true)

func repere(y: Vector3) -> Basis:
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Basis(x, y, x.cross(y))

func boite(t: Vector3) -> Shape3D:
	# boite aux aretes arrondies : roule de facon plus naturelle
	var s := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	var h := t * 0.5
	var r := minf(h.x, minf(h.y, h.z)) * 0.55
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				p.append(Vector3(x * h.x, y * (h.y - r), z * (h.z - r)))
				p.append(Vector3(x * (h.x - r), y * h.y, z * (h.z - r)))
				p.append(Vector3(x * (h.x - r), y * (h.y - r), z * h.z))
	s.points = p
	return s

func inertie(n: String) -> float:
	var piv: Vector3 = infos_j[n].piv
	var somme := [0.0, 0.0]
	for k in membres:
		var dedans := false
		var x: Membre = membres[k]
		while x:
			if x.nom == n: dedans = true
			x = x.parent
		somme[0 if dedans else 1] += membres[k].mass * (membres[k].position.distance_squared_to(piv) + 0.006)
	return somme[0] * somme[1] / (somme[0] + somme[1])

func regle_limites(n: String, plus: float) -> void:
	var b := n.trim_suffix("_l").trim_suffix("_r") if n != "head" else n
	var L: Array = LIM[b]
	var j: Generic6DOFJoint3D = joints[n]
	var s := 1.0 if n.ends_with("_l") else -1.0
	var tr := deg_to_rad(L[4] + plus)
	# flexion : autour de z (vers l'avant = angle negatif pour un membre qui pend, positif pour le tronc)
	var f0 := deg_to_rad(L[0] + plus); var f1 := deg_to_rad(L[1] + plus)
	var e0 := deg_to_rad(L[2] + plus * 0.5); var e1 := deg_to_rad(L[3] + plus * 0.5)
	var z := Vector2(-f0, f1)
	if b in ["spine_02", "spine_03", "head"]: z = Vector2(-f1, f0)
	var y := Vector2(-e0, e1) if s > 0 else Vector2(-e1, e0)
	limites(j, tr, y, z)

func limites(j: Generic6DOFJoint3D, tr: float, y: Vector2, z: Vector2) -> void:
	var P := Generic6DOFJoint3D
	# Godot compte les angles dans le sens inverse de la regle de la main droite
	for q in [["x", Vector2(-tr, tr)], ["y", Vector2(-y.y, -y.x)], ["z", Vector2(-z.y, -z.x)]]:
		j.call("set_flag_" + q[0], P.FLAG_ENABLE_LINEAR_LIMIT, true)
		j.call("set_flag_" + q[0], P.FLAG_ENABLE_ANGULAR_LIMIT, true)
		j.call("set_param_" + q[0], P.PARAM_ANGULAR_LOWER_LIMIT, q[1].x)
		j.call("set_param_" + q[0], P.PARAM_ANGULAR_UPPER_LIMIT, q[1].y)

func fige(oui: bool) -> void:
	for m: Membre in membres.values():
		m.actif = false
		m.freeze = oui
		m.collision_layer = 0 if oui else 8
		m.collision_mask = 0 if oui else 47
	$Corps.process_mode = PROCESS_MODE_DISABLED if oui else PROCESS_MODE_INHERIT

func lance_corps(v_plus := Vector3.ZERO) -> void:
	# le corps physique reprend la pose et l'elan exacts de l'animation
	applique_pose()
	sk.force_update_all_bone_transforms()
	fige(false)
	for m: Membre in membres.values():
		var t := (sk.global_transform * sk.get_bone_global_pose(m.os)).orthonormalized() * m.vers_os.affine_inverse()
		m.freeze = true
		m.global_transform = t
		PhysicsServer3D.body_set_state(m.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, t)
		m.freeze = false
		var v: Array = vit_os.get(m.nom, [Vector3.ZERO, Vector3.ZERO])
		m.linear_velocity = (v[0] as Vector3).limit_length(8.0) + v_plus
		m.angular_velocity = (v[1] as Vector3).limit_length(12.0)
		m.v_avant = m.linear_velocity; m.w_avant = m.angular_velocity
		m.ignore_pas = 3
		m.au_sol = 0.0 if m.nom.begins_with("foot") else 9.0
		m.actif = true
	for n in joints: force_musc[n] = 1.0
	$Capsule.disabled = true
	collision_layer = 0
	t_etat = 0.0; t_sol = -1.0; t_air = 0.0; choc_fort = false; immobile = 0.0
	y_max = global_position.y; h_chute = 0.0
	graine = randf() * 100.0
	for n in membres: solidite[n] = randf_range(0.42, 1.12) if INERT.has(n.trim_suffix("_l").trim_suffix("_r")) else randf_range(0.82, 1.1)

func suit_vitesses(dt: float) -> void:
	for m: Membre in membres.values():
		var t := sk.global_transform * sk.get_bone_global_pose(m.os) * m.vers_os.affine_inverse()
		if os_monde.has(m.nom):
			var a: Transform3D = os_monde[m.nom]
			var q := (t.basis.orthonormalized() * a.basis.orthonormalized().inverse()).get_rotation_quaternion()
			if q.w < 0: q = -q
			vit_os[m.nom] = [(t.origin - a.origin) / dt, (q.get_axis() * q.get_angle() / dt) if q.get_angle() > 1e-4 else Vector3.ZERO]
		os_monde[m.nom] = t

# ------------------------------------------------------------------ actions
func avant() -> Vector3: return Vector3(sin(cap), 0, cos(cap))

func tomber() -> void:
	if etat == E.CHUTE or etat == E.RELEVE and rel_t < 0.3: return
	if etat == E.TREBUCHE:
		etat = E.CHUTE; t_etat = 0.0; etat_change.emit(); return
	combat.lache()
	var v := velocity
	v.y = 0
	dir_chute = v.normalized() if v.length() > 0.8 else avant().rotated(Vector3.UP, [0.0, 0.5, -0.5, 1.4, -1.4, PI, 2.6].pick_random())
	lance_corps()
	# perte d'equilibre : le haut du corps part, les jambes lachent
	var k := 0.35 if Reglages.chute == 1 else 0.95
	for n in ["spine_03", "head", "spine_02", "upperarm_l", "upperarm_r"]: membres[n].linear_velocity += dir_chute * k * (1.0 if n != "spine_02" else 0.6)
	etat = E.CHUTE
	Sons.joue("frottement", global_position + Vector3.UP, 0.5)
	etat_change.emit()

func percute(v: Vector3, elan: float, p: Vector3) -> void:
	# quelque chose le frappe (objet lance, corps projete, voiture)
	if etat != E.DEBOUT: return
	if not Reglages.invincible and elan > 6.0: pv = maxf(5.0, pv - minf(elan, 160.0) * 0.16); pv_change.emit()
	if vivant_ia: vivant_ia.fache = true
	var dv := minf(elan / 77.0, v.length() * 1.15)
	if dv < 0.22:
		secousse_v += v.normalized() * dv * 22.0; return
	if v.length() < 0.5: return
	combat.lache()
	lance_corps()
	dir_chute = Vector3(v.x, 0, v.z).normalized() if Vector2(v.x, v.z).length() > 0.2 else avant()
	for m: Membre in membres.values():
		var k := exp(-m.global_position.distance_squared_to(p) * 5.0)
		m.linear_velocity += v.normalized() * dv * (0.55 + 1.6 * k)
	etat = E.CHUTE; etat_change.emit()

func fonce_dedans(v: Vector3) -> void:
	# il court dans un mur ou un meuble : le corps garde son elan et s'ecrase dessus
	combat.lache()
	velocity = v
	dir_chute = Vector3(v.x, 0, v.z).normalized()
	for n in vit_os: vit_os[n][0] = (vit_os[n][0] as Vector3).lerp(v, 0.6)
	lance_corps()
	for n in ["spine_03", "head"]: membres[n].linear_velocity += dir_chute * 0.8
	etat = E.CHUTE
	Sons.joue("voix", global_position + Vector3.UP * 1.6, 0.4)
	etat_change.emit()

func trebucher() -> void:
	if etat != E.DEBOUT: return
	combat.lache()
	var v := Vector3(velocity.x, 0, velocity.z)
	dir_chute = v.normalized() if v.length() > 0.5 else avant()
	tr_vit = clampf(v.length(), 1.5, 4.6)
	tr_pied = "_l" if phase < 0.5 else "_r"
	tr_duree = randf_range(0.95, 1.45) + (0.15 if v.length() > 3 else 0.0)
	lance_corps(dir_chute * maxf(0.0, 1.1 - v.length()))
	membres["foot" + tr_pied].linear_velocity *= 0.05
	membres["calf" + tr_pied].linear_velocity *= 0.4
	for q in S2: membres["foot" + q].physics_material_override.friction = 0.35
	tr_h = membres["pelvis"].global_position.y
	# la cheville qui vrille en se rattrapant
	if not Reglages.invincible and randf() < (0.16 if v.length() > 3.0 else 0.07): fracture("foot" + tr_pied, membres["foot" + tr_pied].global_position)
	etat = E.TREBUCHE
	Sons.joue("pas", global_position, 0.8, 0.8)
	Sons.joue("voix", global_position + Vector3.UP * 1.6, 0.35)
	etat_change.emit()

func peut_se_relever() -> bool: return etat == E.CHUTE and not mort and not tenu_par and not pilote and t_etat > 0.4 and membres["pelvis"].linear_velocity.length() < 1.6

func se_relever() -> void:
	if not peut_se_relever(): return
	var pel: Membre = membres["pelvis"]
	var g := pel.global_transform * pel.vers_os
	var ro := rg("pelvis").basis.orthonormalized()
	var orient := g.basis.orthonormalized() * ro.inverse()   # repere du modele dans le monde
	var dos := orient.z.y > 0.0
	rel_anim = "relever_dos" if dos else "relever_ventre"
	# pose actuelle memorisee
	rel_de.clear()
	for o in suivis: rel_de[o] = sk.get_bone_pose_rotation(os_id[o])
	var a0 := lit(rel_anim, 0.0)
	var q0 := Basis(sk.get_bone_global_rest(0).basis.get_rotation_quaternion() * a0["pelvis"]) * ro.inverse()
	var tete_a := q0.y; var tete_m := orient.y
	cap = atan2(tete_m.x, tete_m.z) - atan2(tete_a.x, tete_a.z)
	var pp := g.origin
	var e := get_world_3d().direct_space_state
	var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 0.4, pp + Vector3.DOWN * 1.6, 35))
	var y := (r.position.y as float) if r else pp.y - 0.12
	var dec := sk.get_bone_global_rest(0) * (a0["*"] as Vector3)
	var loc := Basis(Vector3.UP, cap) * Vector3(dec.x, 0, dec.z)
	global_position = Vector3(pp.x, y, pp.z) - loc
	velocity = Vector3.ZERO
	modele.transform = Transform3D(Basis(Vector3.UP, cap), Vector3.ZERO)
	var inv := (sk.global_transform * sk.get_bone_global_rest(0)).affine_inverse()
	rel_de_bassin = inv * g.origin
	rel_de["pelvis"] = (inv.basis.orthonormalized() * g.basis.orthonormalized()).get_rotation_quaternion()
	fige(true)
	rel_a = global_position
	rel_b = place_libre(global_position, Vector3(pp.x, y, pp.z))
	pv = maxf(pv, 35.0); degats = minf(degats, 25.0); sonne = 0.0
	rel_t = 0.0
	etat = E.RELEVE
	Sons.joue("frottement", pp, 0.6)
	etat_change.emit()

func place_libre(voulu: Vector3, corps: Vector3) -> Vector3:
	# ou il se remet debout sans traverser un mur ni marcher dans le vide
	var e := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new(); c.radius = 0.25; c.height = 1.6
	q.shape = c; q.collision_mask = DECOR
	var essais := [voulu, corps]
	for r in [0.3, 0.6, 0.95]:
		for i in 8: essais.append(corps + Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * r)
	for x: Vector3 in essais:
		# visible depuis le corps, libre, et avec un sol
		if e.intersect_ray(PhysicsRayQueryParameters3D.create(corps + Vector3.UP * 0.35, x + Vector3.UP * 0.35, DECOR)): continue
		var s := e.intersect_ray(PhysicsRayQueryParameters3D.create(x + Vector3.UP * 0.6, x + Vector3.DOWN * 0.5, DECOR | 2))
		if s.is_empty(): continue
		q.transform.origin = Vector3(x.x, s.position.y + 1.12, x.z)
		if e.intersect_shape(q, 1).is_empty(): return Vector3(x.x, s.position.y, x.z)
	return corps

func soigne() -> void:
	for n in casses: if joints.has(n): regle_limites(n, 0.0)
	for o in pli: sk.set_bone_pose_rotation(os_id[o], Quaternion.IDENTITY)
	for o in os_sortis: if is_instance_valid(o): o.queue_free()
	os_sortis.clear(); pli.clear()
	balles.clear(); mal = ""; douleur = 0.0
	casses.clear(); degats = 0.0; mort = false; pv = 100.0; sonne = 0.0
	poing = {"_l": 0.28, "_r": 0.28}
	sang.nettoie_sur(self)
	pv_change.emit()

func soigner() -> void:
	if etat in [E.TREBUCHE] or casses.is_empty() and balles.is_empty() and pv >= 100.0 and not mort: return
	soigne()
	for n in joints: force_musc[n] = 1.0
	Sons.joue("frottement", centre(), 0.5)
	etat_change.emit()

func revivre(p: Vector3, c := 0.0) -> void:
	modele.visible = true
	fige(true); soigne(); combat.lache(); tenu_par = null; pilote = null
	global_position = p; velocity = Vector3.ZERO; cap = c; vit = 0.0
	modele.transform = Transform3D(Basis(Vector3.UP, c), Vector3.ZERO)
	$Capsule.disabled = false; collision_layer = 4
	os_monde.clear(); vit_os.clear(); v_prec = Vector3.ZERO; secousse = Vector3.ZERO; secousse_v = Vector3.ZERO
	etat = E.DEBOUT; echantillonne(0.0); applique_pose(); etat_change.emit()

func point(z: String) -> Vector3:
	# centre d'une partie du corps, dans le monde
	if etat in [E.CHUTE, E.TREBUCHE]: return membres[z].global_position
	var m: Membre = membres[z]
	return sk.global_transform * sk.get_bone_global_pose(m.os) * m.vers_os.affine_inverse() * Vector3.ZERO

func centre() -> Vector3:
	if etat in [E.CHUTE, E.TREBUCHE]: return membres["pelvis"].global_position.lerp(membres["spine_03"].global_position, 0.5)
	if etat == E.RELEVE: return (sk.global_transform * sk.get_bone_global_pose(os_id["spine_02"])).origin
	return global_position + Vector3.UP * 1.2

func vitesse() -> Vector3:
	return membres["pelvis"].linear_velocity if etat in [E.CHUTE, E.TREBUCHE] else velocity

# ------------------------------------------------------------------ boucle
func _physics_process(dt: float) -> void:
	t_etat += dt
	sonne = maxf(0.0, sonne - dt)
	if vivant_ia: vivant_ia.pense(dt)
	combat.avance(dt)
	match etat:
		E.DEBOUT: marche(dt)
		E.TREBUCHE: trebuche(dt)
		E.CHUTE: chute(dt)
		E.RELEVE: releve(dt)

func marche(dt: float) -> void:
	var d := Vector3(entree.x, 0, entree.y).limit_length(1.0)
	var but := d * vitesse_max()
	var elan := combat.elan()
	if elan != Vector3.INF: but = elan
	var h := Vector3(velocity.x, 0, velocity.z)
	h = h.move_toward(but, dt * ((9.0 if but.length() > h.length() else 13.0) if elan == Vector3.INF else 40.0))
	velocity = Vector3(h.x, velocity.y - 9.81 * dt, h.z)
	combat.sens_marche = 1.0
	if combat.cible_regard != Vector3.INF:
		var c := combat.cible_regard - global_position
		cap = lerp_angle(cap, atan2(c.x, c.z), 1.0 - exp(-dt * 11.0))
		if h.length() > 0.1 and h.normalized().dot(avant()) < -0.35: combat.sens_marche = -1.0
	elif h.length() > 0.15:
		cap = lerp_angle(cap, atan2(h.x, h.z), 1.0 - exp(-dt * (10.0 if vit < 2.5 else 7.0)))
	if is_on_floor(): t_air = 0.0
	else: t_air += dt
	var avant_v := velocity
	move_and_slide()
	var course := Vector3(avant_v.x, 0, avant_v.z)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		var n := c.get_normal()
		if n.y > 0.6: continue
		n.y = 0; n = n.normalized()
		var choc := maxf(0.0, -course.dot(n))
		if o is Perso:
			if choc > 3.0 and o.etat == E.DEBOUT:
				o.percute(course, choc * 60.0, c.get_position())
				if randf() < 0.55: fonce_dedans(avant_v * 0.6); return
			elif choc > 0.5: o.velocity += -n * choc * 0.3
			continue
		if o is Objet:
			if o.seuil < 1e8 and choc > 0.5: o.choque(choc * 0.9, c.get_position())
			if not o.freeze:
				o.sleeping = false
				o.apply_impulse(-n * minf(o.mass * (0.05 if choc < 2.5 else 0.45), 1.1 if choc < 2.5 else 60.0) * maxf(0.2, choc), c.get_position() - o.global_position)
			if choc > 2.7 and o.mass > 1.5 and (not o.type.begins_with("vitre")):
				var haut: float = o.global_position.y + (Transform3D(o.global_basis, Vector3.ZERO) * AABB(-_taille(o) * 0.5, _taille(o))).size.y * 0.5 - global_position.y
				if haut < 1.0: velocity = course; trebucher()
				else: fonce_dedans(avant_v)
				return
			if o.type.begins_with("vitre") and choc > 2.7: velocity = course; trebucher(); return
		elif choc > 3.0 and not sur_escalier(-n) and not sur_escalier(Vector3.ZERO):
			if obstacle(-n, choc): return
			if etat == E.DEBOUT and pas_de_marche(-n): fonce_dedans(avant_v); return
	if d.length() > 0.3 and is_on_wall() and obstacle(course.normalized() if course.length() > 0.3 else d.normalized(), 0.0): return
	var reel := get_real_velocity(); reel.y = 0
	vit = lerpf(vit, reel.length(), 1.0 - exp(-dt * 14.0))
	if vit < 0.04: vit = 0.0
	modele.transform = Transform3D(Basis(Vector3.UP, cap), Vector3.ZERO)
	echantillonne(dt)
	combat.pose_coup(dt)
	finitions(dt)
	applique_pose()
	maj_doigts(1.0 - exp(-dt * 14.0))
	suit_vitesses(dt)
	# le sol se derobe vraiment (pas une simple marche) : le corps prend le relais
	if t_air > 0.12 and velocity.y < -1.0:
		var e := get_world_3d().direct_space_state
		var vide := true
		for q in [Vector3.ZERO, avant() * 0.3, avant() * -0.3]:
			if e.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + q + Vector3.UP * 0.2, global_position + q + Vector3.DOWN * 0.75, 51)): vide = false
		if vide:
			combat.lache()
			dir_chute = h.normalized() if h.length() > 0.2 else avant()
			lance_corps(); etat = E.CHUTE; etat_change.emit()

func sur_escalier(dir: Vector3) -> bool:
	var a := global_position + dir * 0.5 + Vector3.UP * 0.6
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 1.3, 16)).is_empty()

func _taille(o: Objet) -> Vector3:
	var t: Array = Objet.info(o.type).taille
	return Vector3(t[0], t[1], t[2])

func pas_de_marche(dir: Vector3) -> bool:
	# un vrai mur a hauteur de torse, pas un escalier
	var a := global_position + Vector3.UP * 1.15
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dir * 0.9, 1)).is_empty()

func obstacle(dir: Vector3, v: float) -> bool:
	# un rebord : on l'enjambe en marchant, on s'y prend les pieds en courant
	var e := get_world_3d().direct_space_state
	var a := global_position + dir * 0.42
	var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.25, a + Vector3.UP * 0.03, 1))
	if r.is_empty(): return false
	var haut: float = r.position.y - global_position.y
	if haut < 0.05 or haut > 1.1: return false
	if v > 3.0 and haut > 0.12:
		velocity = dir * v
		trebucher()
		return true
	if haut < 0.34 and r.normal.y > 0.8:
		global_position += Vector3.UP * (haut + 0.02) + dir * 0.09
	return false

func cible_rel(p: Dictionary, n: String) -> Quaternion:
	match infos_j[n].b:
		"spine_02": return p["spine_01"] * p["spine_02"]
		"head": return p["neck_01"] * p["head"]
		"upperarm": return p["clavicle" + n.right(2)] * p[n]
	return p[n]

func rel_modele(n: String, r: Quaternion) -> Quaternion:
	# r : rotation dans le repere du modele, depuis la pose de reference
	var m: Membre = membres[n]
	var bp := rg(m.parent.nom).basis.get_rotation_quaternion()
	return bp.inverse() * r * bp * (repos_rel[n] as Quaternion)

func muscle(n: String, but: Quaternion, w: float, k: float, dt: float) -> void:
	k *= force_musc[n]
	var c: Membre = membres[n]
	var p := c.parent
	var I: float = infos_j[n].I
	var wr := c.angular_velocity - p.angular_velocity
	var err := Vector3.ZERO
	if k > 0.002:
		var q := p.global_basis.get_rotation_quaternion() * but * c.global_basis.get_rotation_quaternion().inverse()
		if q.w < 0: q = -q
		var a := q.get_angle()
		if a > 1e-4: err = q.get_axis() * a
	# la torsion se calcule a part : un membre tourne tres facilement dans son axe
	var l: Vector3 = c.global_basis * (infos_j[n].l_loc as Vector3)
	var tronc: bool = not INERT.has(infos_j[n].b)
	var et := err.dot(l); var wt := wr.dot(l)
	if tronc: et = 0.0; wt = 0.0
	err -= l * et; wr -= l * wt
	var kp := w * w * k
	var kd := 2.0 * w * k + 1.1     # la fin : frottement passif de l'articulation
	var den := 1.0 + kd * dt + kp * dt * dt
	var t := (err * kp - wr * (kd + kp * dt)) * I / den
	t = t.limit_length(COUPLE[infos_j[n].b] * maxf(k, 0.12))
	var tt := l * ((et * kp - wt * (kd + 2.0 + kp * dt)) * (infos_j[n].It as float) / (den + 2.0 * dt))
	c.apply_torque(tt)
	p.apply_torque(-tt)
	moment(n, t)

func moment(n: String, t: Vector3) -> void:
	# le muscle fait tourner toute la chaine (cuisse + mollet + pied) comme un bloc :
	# chaque segment recoit sa part exacte, sans attendre que les articulations la transmettent
	var c: Membre = membres[n]
	var p := c.parent
	var T := t.length()
	if T < 1e-5: return
	var u := t / T
	var piv: Vector3 = c.global_transform * (infos_j[n].piv_loc as Vector3)
	var I := 0.0
	for d: Membre in infos_j[n].chaine: I += d.mass * u.cross(d.global_position - piv).length_squared() + float(d.get_meta("ip"))
	var a := t / I
	var somme := Vector3.ZERO
	for d: Membre in infos_j[n].chaine:
		var f := a.cross(d.global_position - piv) * d.mass
		d.apply_central_force(f)
		d.apply_torque(a * float(d.get_meta("ip")))
		somme += f
	reaction(infos_j[n].socle, piv, -somme, -t)

func reaction(socle: Array, piv: Vector3, F: Vector3, t: Vector3) -> void:
	# l'autre cote (le tronc pour un bras ou une jambe) encaisse la reaction, en bloc lui aussi
	var M := 0.0
	var com := Vector3.ZERO
	for d: Membre in socle: M += d.mass; com += d.global_position * d.mass
	com /= M
	var tq := t + (piv - com).cross(F)
	var u := tq.normalized()
	var I := 0.0
	for d: Membre in socle: I += d.mass * u.cross(d.global_position - com).length_squared() + float(d.get_meta("ip"))
	var a := tq / I
	for d: Membre in socle:
		d.apply_central_force((F / M + a.cross(d.global_position - com)) * d.mass)
		d.apply_torque(a * float(d.get_meta("ip")))

func pointe(n: String, dir: Vector3, w: float, k: float, dt: float) -> void:
	# oriente un membre vers une direction du monde (reflexe des bras)
	k *= force_musc[n]
	if k < 0.01: return
	var c: Membre = membres[n]
	var l: Vector3 = c.global_basis * (infos_j[n].l_loc as Vector3)
	var ax := l.cross(dir)
	var s := ax.length()
	if s < 1e-3: return
	var err := ax / s * atan2(s, l.dot(dir))
	var I: float = infos_j[n].I
	var wr := c.angular_velocity - c.parent.angular_velocity
	wr -= l * wr.dot(l)
	var kp := I * w * w * k
	var kd := 2.0 * I * w * k
	var t := (err * kp - wr * (kd + kp * dt)) / (1.0 + (kd * dt + kp * dt * dt) / I)
	t = t.limit_length(COUPLE[infos_j[n].b] * k)
	moment(n, t)

func touche_sol() -> bool:
	for n in ["pelvis", "spine_02", "spine_03", "head", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r"]:
		if membres[n].au_sol < 0.03: return true
	return false

func trebuche(dt: float) -> void:
	var pel: Membre = membres["pelvis"]
	var x := t_etat / tr_duree
	var ch: Membre = membres["spine_03"]
	# les jambes courent apres le corps, le buste part en avant, l'aide faiblit
	var vh := Vector3(pel.linear_velocity.x, 0, pel.linear_velocity.z)
	phase = fposmod(phase + clampf(1.1 + vh.length() * 0.2, 1.25, 2.1) * dt, 1.0)
	var c := melange(lit("marche", phase * anims["marche"].length), lit("course", (phase + decal_course) * anims["course"].length), clampf(0.55 + vh.length() * 0.15, 0, 1))
	var droit := Quaternion(Vector3.UP, atan2(dir_chute.x, dir_chute.z)) * sk.get_bone_global_rest(0).basis.get_rotation_quaternion()
	var aide := clampf(1.55 - x * 1.2, 0, 1)
	for n in joints:
		var b: String = infos_j[n].b
		if b in ["thigh", "calf", "foot"]:
			var accroche: bool = n.ends_with(tr_pied) and t_etat < 0.22
			var but_j := cible_rel(c, n)
			if b == "thigh":
				# le pas vise le monde, pas le bassin qui bascule : le pied passe devant
				var lateral := Vector3.UP.cross(dir_chute)
				var gm: Quaternion = Quaternion(lateral, -0.42) * droit * c["pelvis"] * c[n]
				var lj: Vector3 = gm * (infos_j[n].l_loc as Vector3); dbg[n.right(2)] = rad_to_deg(atan2(lj.dot(dir_chute), -lj.y))
				but_j = pel.global_basis.get_rotation_quaternion().inverse() * gm
			muscle(n, but_j, 19.0 if b == "thigh" else 17.0, 0.15 if accroche else lerpf(1.25, 0.6, clampf(x, 0, 1)), dt)
		elif b in ["upperarm", "lowerarm", "hand"]:
			if b == "upperarm":
				var s := 1.0 if n.ends_with("_l") else -1.0
				var a := t_etat * 11.0 + s * 1.2 + graine
				var lat := (ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()) * Vector3(s, 0, 0)
				var but := (lat * 0.9 + dir_chute * (0.55 + 0.6 * sin(a)) + Vector3.UP * (0.15 + 0.55 * cos(a)) + Vector3.DOWN * x * 0.5).normalized()
				pointe(n, but, 11.0, 0.8, dt)
				muscle(n, repos_rel[n], 5.0, 0.05, dt)
			elif b == "lowerarm": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.7)), 11.0, 0.6, dt)
			else: muscle(n, repos_rel[n], 9.0, 0.5, dt)
		elif b == "head": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.25 * x)), 12.0, 0.8, dt)
		else: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.18 + 0.12 * sin(t_etat * 9.0))), 14.0, 0.9, dt)
	# equilibre qui se perd : hauteur du bassin et inclinaison du buste
	var mt := 77.0
	var but_h := tr_h - 0.05 - 0.2 * smoothstep(0.15, 1.1, x)
	var pied_y := minf(membres["foot_l"].global_position.y, membres["foot_r"].global_position.y)
	var appui: bool = membres["foot_l"].au_sol < 0.12 or membres["foot_r"].au_sol < 0.12
	if not appui: aide *= 0.35
	if pel.global_position.y - pied_y < 1.15:
		var f := (but_h - pel.global_position.y) * 130.0 - pel.linear_velocity.y * 20.0 + 9.81
		pel.apply_central_force(Vector3.UP * mt * clampf(f, 0.0, 17.0) * aide)
	var vb := tr_vit * (1.0 if x < 0.7 else 0.85)
	pel.apply_central_force((dir_chute * vb - vh) * mt * 3.2 * aide)
	var incl := deg_to_rad(lerpf(14, 66, smoothstep(0.0, 1.0, x)))
	var haut := (Vector3.UP * cos(incl) + dir_chute * sin(incl)).normalized()
	var tot := ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()
	var tz := tot * Vector3.UP
	var tq := tz.cross(haut) * 420.0 * aide - ch.angular_velocity * 26.0 * aide
	# garde le buste face a la chute
	tq += tot.z.cross(dir_chute) * Vector3(0, 1, 0) * 90.0 * aide
	ch.apply_torque(tq.limit_length(330.0))
	var top := pel.global_basis * rg("pelvis").basis.orthonormalized().inverse()
	var hb := (Vector3.UP * cos(incl * 0.45) + dir_chute * sin(incl * 0.45)).normalized()
	pel.apply_torque((top.y.cross(hb) * 460.0 * aide - pel.angular_velocity * 24.0 * aide + top.z.cross(dir_chute) * Vector3(0, 1, 0) * 90.0 * aide).limit_length(340.0))
	if x > 1.0 or t_etat > 0.25 and touche_sol() or pel.global_position.y < tr_h - 0.45:
		etat = E.CHUTE; t_etat = 0.0
		etat_change.emit()

func chute(dt: float) -> void:
	if t_etat <= dt * 1.5: for q in S2: membres["foot" + q].physics_material_override.friction = 0.95
	var pel: Membre = membres["pelvis"]
	var ch: Membre = membres["spine_03"]
	var mode: int = Reglages.chute
	var sol := touche_sol()
	var pieds: bool = membres["foot_l"].au_sol < 0.1 or membres["foot_r"].au_sol < 0.1
	if sol or pieds: t_air = 0.0
	else: t_air += dt
	if sol and t_sol < 0: t_sol = 0.0
	if t_sol >= 0: t_sol += dt
	y_max = maxf(y_max, pel.global_position.y)
	var v := pel.linear_velocity
	# resistance de l'air sur les grandes chutes (vitesse limite ~ 53 m/s)
	if v.length() > 6.0 and not pilote:
		for m: Membre in membres.values(): m.apply_central_force(-m.linear_velocity * m.linear_velocity.length() * 0.0035 * m.mass)
	var k := 0.0       # tonus general
	match mode:
		0: k = 0.85 if t_sol < 0 else 0.85 * exp(-maxf(t_sol - 0.12, 0.0) * (9.0 if choc_fort else 4.0))
		1: k = 0.0
		2: k = 0.95 if t_sol < 0 else maxf(0.22, 0.95 - t_sol * 0.3)
	if mort: k = 0.0
	if sonne > 0.0: k *= clampf(1.0 - sonne * 2.5, 0.0, 1.0)
	if tenu_par: k = minf(k, 0.35)
	if t_sol > 0.0 and not mort: douleur = maxf(0.0, douleur - dt)
	if mal != "" and t_sol > 0.3 and not mort and sonne <= 0.0 and mode != 1 and not tenu_par and (balles.has(mal) or casses.has(mal)):
		souffre(dt)
		immobile = immobile + dt if v.length() < 0.6 else 0.0
		return
	if pilote and not mort:
		pilote.corps(self, dt); return
	var plane := t_air > 0.45 and v.y < -3.0
	for n in joints:
		var b: String = infos_j[n].b
		var s := 1.0 if n.ends_with("_l") else -1.0
		if k < 0.015:
			muscle(n, repos_rel[n], 4.0, 0.012, dt)
			continue
		var a := t_etat * 7.5 + graine + s * 1.4
		match b:
			"thigh":
				if plane: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.7 + 0.75 * sin(a * 0.8))), 9.0, k * 0.7, dt)
				elif t_sol < 0: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.55)), 8.0, k * 0.3, dt)
				else: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -0.75 if mode == 2 else -0.3)), 7.0, k * 0.5, dt)
			"calf":
				if plane: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.85 + 0.6 * cos(a * 0.8))), 9.0, k * 0.7, dt)
				elif t_sol < 0: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 1.0)), 8.0, k * 0.28, dt)
				else: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 1.1 if mode == 2 else 0.5)), 7.0, k * 0.45, dt)
			"foot": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.3)), 9.0, k * 0.4, dt)
			"upperarm":
				var tot := ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()
				var lat := tot * Vector3(s, 0, 0)
				var but: Vector3
				if plane and v.y > -40.0 and not proche_sol(3.0):
					but = (lat * 0.8 + Vector3(sin(a) * 0.9, 0.35 + cos(a) * 0.9, cos(a * 0.7) * 0.5)).normalized()
				elif mode == 2 and t_sol >= 0:
					but = (tot * Vector3(s * 0.25, 0.55, 0.8)).normalized()      # protege la tete
				else:
					# les mains cherchent le sol, la ou le corps va tomber
					var sens := Vector3(ch.linear_velocity.x, 0, ch.linear_velocity.z)
					sens = sens.normalized() if sens.length() > 0.4 else dir_chute
					but = (Vector3.DOWN * 0.75 + sens * 0.85 + lat * 0.35).normalized()
				pointe(n, but, 13.0, k, dt)
				muscle(n, repos_rel[n], 5.0, 0.04, dt)
			"lowerarm": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, -1.7 if mode == 2 and t_sol >= 0 else -0.45)), 13.0, k * 0.85, dt)
			"hand": muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.5)), 10.0, k * 0.5, dt)
			"head":
				# la tete se detourne du sol
				var tot2 := ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()
				var f := 0.55 if tot2.z.y > -0.1 else -0.45
				muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, f)), 13.0, k, dt)
			_: muscle(n, rel_modele(n, Quaternion(Vector3.RIGHT, 0.28 if mode == 2 else 0.1)), 11.0, k * 0.7, dt)
	# respiration au sol, tant qu'il vit
	if not mort and t_sol > 0.6:
		var r := sin(t_etat * 2.6) * 7.0
		var ax := (ch.global_basis * rg("spine_03").basis.orthonormalized().inverse()).x
		ch.apply_torque(ax * r); membres["spine_02"].apply_torque(-ax * r)
	immobile = immobile + dt if v.length() < 0.15 else 0.0
	if mort and immobile > 0.5 and immobile < 1.0:
		var tete: Membre = membres["head"]
		var e := get_world_3d().direct_space_state
		var q := e.intersect_ray(PhysicsRayQueryParameters3D.create(tete.global_position, tete.global_position + Vector3.DOWN * 0.6, 1))
		if q: sang.demarre_flaque(q.position, q.normal)

func proche_sol(d: float) -> bool:
	var p: Vector3 = membres["pelvis"].global_position
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * d, 1)).is_empty()

func releve(dt: float) -> void:
	# sans mal il se releve d'un bond ; blesse, lentement
	var g0 := smoothstep(0.0, 1.3, gravite())
	rel_t += dt * lerpf(3.1, 0.85, g0)
	var a := lit(rel_anim, maxf(0.0, rel_t - lerpf(-0.35, 0.45, g0)))
	var k := smoothstep(0.0, 0.75, rel_t)
	var fin: float = anims[rel_anim].length + 0.45
	if jambe_cassee() == "2": fin = 1.6
	pose = melange(rel_de.merged({"*": rel_de_bassin}), a, k)
	global_position = rel_a.lerp(rel_b, smoothstep(0.5, fin, rel_t))
	if rel_t > fin - 0.7:
		var g := pose
		vit = 0.0; echantillonne(0.0)
		pose = melange(g, pose, smoothstep(fin - 0.7, fin, rel_t))
	bassin = pose["*"]
	bras_ballants(dt, Vector3.ZERO)
	tient_plaie(smoothstep(0.6, 1.6, rel_t))
	applique_pose()
	if rel_t >= fin:
		$Capsule.disabled = false; collision_layer = 4
		etat = E.DEBOUT; vit = 0.0; t_air = 0.0; os_monde.clear(); vit_os.clear(); velocity = Vector3.ZERO; v_prec = Vector3.ZERO
		etat_change.emit()

func _process(_dt: float) -> void:
	if mat_habits:
		# le vent relatif gonfle et fait claquer le t-shirt
		var v := vent - vitesse()
		vent_lisse = vent_lisse.lerp(v, 0.15)
		mat_habits.set_shader_parameter("vent", sk.global_basis.inverse() * vent_lisse)
	if etat in [E.CHUTE, E.TREBUCHE]: maj_doigts(0.12)
	if etat in [E.CHUTE, E.TREBUCHE]:
		var pel: Membre = membres["pelvis"]
		modele.global_transform = Transform3D(Basis(Vector3.UP, cap), pel.global_position - Vector3.UP * 0.95)
		suis_corps()

func suis_corps() -> void:
	# le squelette visible epouse les segments physiques
	var inv := sk.global_transform.affine_inverse()
	var g := {}
	for n in membres:
		var m: Membre = membres[n]
		g[n] = inv.basis.orthonormalized() * (m.global_transform * m.vers_os).basis.orthonormalized()
	var pel: Membre = membres["pelvis"]
	var rac := sk.get_bone_global_rest(0)
	sk.set_bone_pose_position(os_id["pelvis"], rac.affine_inverse() * (inv * (pel.global_transform * pel.vers_os).origin))
	var glob := {"Root": rac.basis.get_rotation_quaternion()}
	for o in suivis:
		var pa := sk.get_bone_name(sk.get_bone_parent(os_id[o]))
		var q: Quaternion
		if g.has(o): q = (g[o] as Basis).get_rotation_quaternion()
		else:
			var r := sk.get_bone_rest(os_id[o]).basis.get_rotation_quaternion()
			q = glob[pa] * r
			if pli.has(o): q = q * (pli[o] as Quaternion)
			if o == "spine_01": q = entre("pelvis", "spine_02", o, g, 0.5)
			elif o == "neck_01": q = entre("spine_03", "head", o, g, 0.45)
		glob[o] = q
		sk.set_bone_pose_rotation(os_id[o], (glob[pa] as Quaternion).inverse() * q)

func entre(a: String, b: String, o: String, g: Dictionary, k: float) -> Quaternion:
	var qa := (g[a] as Basis).get_rotation_quaternion() * rg(a).basis.get_rotation_quaternion().inverse()
	var qb := (g[b] as Basis).get_rotation_quaternion() * rg(b).basis.get_rotation_quaternion().inverse()
	return qa.slerp(qb, k) * rg(o).basis.get_rotation_quaternion()

# ------------------------------------------------------------------ chocs
func sur_choc(m: Membre, v: float, p: Vector3, n: Vector3, o: Object) -> void:
	var b: String = m.nom.trim_suffix("_l").trim_suffix("_r") if not m.nom in ["pelvis", "head"] else m.nom
	var mou := 1.0
	var mat := "beton"
	if o is Perso:
		if o == self: return
		if v > 1.5: o.percute(m.linear_velocity, v * 38.0, p)
		mou = 0.6; mat = "chair"
	elif o is Objet:
		mat = o.matiere
		if mat in ["tissu", "caoutchouc", "carton"]: mou = 0.4
		o.choque.call_deferred(v * (o.mass + 14.0) / o.mass * clampf(m.mass / 6.0, 0.35, 1.3), p)
	elif o is Node and o.has_meta("matiere"):
		mat = o.get_meta("matiere")
		if mat == "tissu": mou = 0.35
		if mat == "herbe": mou = 0.8
		if o.has_meta("rebond"): mou = 0.15
	var gros: bool = b in ["pelvis", "spine_02", "spine_03", "thigh", "head"]
	if v > 1.6:
		var f := clampf((v - 1.0) / 8.0, 0.06, 1.0)
		if mou < 0.6: Sons.joue("tissu", p, f)
		elif gros: Sons.joue("corps", p, f)
		else: Sons.joue("chair" if v > 3.0 else "pas", p, f * 0.7)
		if mat == "metal" and v > 2.5: Sons.joue("metal", p, f * 0.7, 0.8)
		elif mat == "voiture" and v > 2.5: Sons.joue("voiture", p, f)
	if etat == E.CHUTE and gros and v > 3.0: choc_fort = true
	if joueur and gros and v > 2.2 and etat == E.CHUTE and Reglages.secousses: get_tree().call_group("camera", "secoue", clampf(v / 14.0, 0, 1))
	v *= mou
	if Reglages.invincible or etat == E.RELEVE: return
	if v > 6.0 and Reglages.gore >= 2 and (b == "head" or v > 7.5):
		if mou == 1.0 and not o is Objet: sang.jet(p, n if n.dot(m.global_position - p) > 0 else -n, v)
		tache_corps(m, p)
	if mort: return
	if v > 3.5: degats += (v - 3.5) * (3.0 if b == "head" else 1.6 if gros else 0.8)
	# une arete de meuble casse plus facilement qu'un sol plat
	var dur := 1.3 if o is Objet and mat in ["bois", "metal", "beton"] else 1.0
	casse_peut_etre(m.nom, b, v * dur, p)
	# en se rattrapant sur la main, l'effort remonte dans l'avant-bras puis le bras
	if b == "hand" and v > 2.4:
		var s := m.nom.right(2)
		casse_peut_etre("lowerarm" + s, "lowerarm", v * 0.95, p)
		casse_peut_etre("upperarm" + s, "upperarm", v * 0.7, p)
	elif b == "foot" and v > 4.0:
		casse_peut_etre("calf" + m.nom.right(2), "calf", v * 0.95, p)
		casse_peut_etre("thigh" + m.nom.right(2), "thigh", v * 0.75, p)
	if (b == "head" and v > 9.0) or (b in ["spine_03", "spine_02", "pelvis"] and v > 14.0) or degats > 60.0:
		mort = true
		Sons.joue("mort", membres["head"].global_position, 0.6)
		mort_subite.emit()

func tache_corps(m: Membre, p: Vector3) -> void:
	var cote := (m.global_position - p).normalized()
	if randf() < 0.6: sang.tache(m.global_position - cote * 0.03, -cote, randf_range(0.09, 0.17) * (1.4 if Reglages.gore == 3 else 1.0), attache(m.nom))

func casse_peut_etre(n: String, b: String, v: float, p: Vector3) -> void:
	if v > CASSE[b] * float(solidite.get(n, 1.0)) and not casses.has(n): fracture(n, p)

func fracture(n: String, p: Vector3) -> void:
	if casses.has(n) or Reglages.invincible: return
	casses[n] = true
	mal = n; douleur = maxf(douleur, randf_range(2.0, 3.6))
	var b: String = n.trim_suffix("_l").trim_suffix("_r") if not n in ["pelvis", "head"] else n
	Sons.joue("os", p, 0.95)
	if Reglages.gore >= 2: Sons.joue("sang", p, 0.35 if Reglages.gore == 2 else 0.7)
	if joints.has(n):
		force_musc[n] = 0.0
		if not b in ["head", "spine_03", "spine_02"]: regle_limites.call_deferred(n, [0, 12, 30, 55][Reglages.gore])
	if b in ["thigh", "calf", "upperarm", "lowerarm"]:
		# le membre plie en plein milieu
		var a := randf() * TAU
		pli[b + "b" + n.right(2)] = Quaternion(Vector3(cos(a), 0, sin(a)), deg_to_rad([0, 9, 20, 34][Reglages.gore] * randf_range(0.8, 1.15)))
		if Reglages.gore == 3 and (os_sortis.size() < 1 or randf() < 0.5): os_visible(b + "b" + n.right(2), Vector3(cos(a), 0, sin(a)), b)
	var cote2 := " gauche" if n.ends_with("_l") else " droit" if n.ends_with("_r") else ""
	if b == "foot": cote2 = cote2.replace("droit", "droite")
	var t: String = NOMS[b] + cote2 + (" cassées" if b == "spine_03" else " cassée" if b in ["foot", "spine_02"] else " fracturé" if b == "head" else " cassé")
	blessure.emit(t)
	if randf() < 0.7: Sons.joue("voix", membres["head"].global_position, 0.6)

func os_visible(o: String, axe: Vector3, b: String) -> void:
	# fracture ouverte : l'eclat perce du cote ou le membre se plie
	var at := BoneAttachment3D.new()
	at.bone_name = o
	sk.add_child(at)
	var m: Node3D = load("res://assets/os_casse.glb").instantiate()
	at.add_child(m)
	var dehors := axe.cross(Vector3.UP).normalized()
	if pli[o] * Vector3.UP != Vector3.UP and dehors.dot(pli[o] * Vector3.UP) > 0: dehors = -dehors
	var r: float = {"thigh": 0.066, "calf": 0.046, "upperarm": 0.04, "lowerarm": 0.031}[b]
	var y := (dehors + Vector3.UP * 0.5).normalized()
	var x := Vector3.UP.cross(dehors).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)) * (1.25 if b == "thigh" else 0.8 if b == "lowerarm" else 1.0), dehors * r)
	for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var mt := StandardMaterial3D.new()
		mt.vertex_color_use_as_albedo = true; mt.roughness = 0.28; mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material_override = mt; q.layers = 2
	os_sortis.append(at)
	for i in 3: sang.tache(sk.global_transform * sk.get_bone_global_pose(os_id[o]) * (dehors * r + Vector3(randf_range(-0.03, 0.03), randf_range(-0.05, 0.05), 0)), sk.global_basis * sk.get_bone_global_pose(os_id[o]).basis * dehors, randf_range(0.12, 0.2), attache(o))
