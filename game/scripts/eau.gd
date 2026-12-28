class_name Eau extends Node3D
## Un plan d'eau : houle partagee avec le shader, poussee d'Archimede, trainee, eclaboussures.
var niveau := 0.0
var zone := Rect2(-1000, -1000, 2000, 2000)
var houle := 0.0
var t := 0.0
var mat: ShaderMaterial
var ronds: Array[Vector4] = []
var avant := {}              # corps -> profondeur au pas precedent
var pause_pl := {}
var brume := Color(0.02, 0.16, 0.2)
var flotteurs: Array = []    # [noeud, transform de repos, demi longueur, demi largeur, retard]
static var tex_goutte: Texture2D
const DENS := {"bois": 0.55, "metal": 1.9, "tissu": 0.75, "carton": 0.35, "plastique": 0.28, "caoutchouc": 0.32, "verre": 2.2, "ceramique": 2.1, "beton": 2.4, "voiture": 1.25}
const SPEC := {"baril": 0.3, "bouee": 0.16, "gilet": 0.14, "ballon": 0.09, "canard": 0.16, "tonneau": 0.45, "bonbonne": 0.4, "fut": 0.32, "balise": 0.3, "jerrican": 0.35, "bouteille": 0.7, "extincteur": 1.5}

static func bruit_normal(freq: float, relief: float) -> NoiseTexture2D:
	var x := NoiseTexture2D.new(); x.width = 512; x.height = 512; x.seamless = true; x.as_normal_map = relief > 0.0; x.bump_strength = relief; x.generate_mipmaps = true
	var b := FastNoiseLite.new(); b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; b.frequency = freq; b.fractal_octaves = 4; x.noise = b
	return x

func surface(z: Rect2, y: float, h: float, clapot: float, detail: float, fond: Color, absorbe: Vector3) -> void:
	add_to_group("eau")
	zone = z; niveau = y; houle = h
	for i in 12: ronds.append(Vector4.ZERO)
	mat = ShaderMaterial.new(); mat.shader = load("res://scripts/eau.gdshader")
	mat.set_shader_parameter("rides", bruit_normal(0.012, 7.0))
	var mo := NoiseTexture2D.new(); mo.width = 512; mo.height = 512; mo.seamless = true; mo.generate_mipmaps = true
	var b := FastNoiseLite.new(); b.noise_type = FastNoiseLite.TYPE_CELLULAR; b.frequency = 0.035; b.fractal_octaves = 3; mo.noise = b
	mat.set_shader_parameter("mousse", mo)
	mat.set_shader_parameter("houle", h); mat.set_shader_parameter("clapot", clapot); mat.set_shader_parameter("fond", fond); mat.set_shader_parameter("absorbe", absorbe)
	mat.set_shader_parameter("pas_reflet", [0, 16, 28][Reglages.qualite])
	brume = fond
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = z.size
	p.subdivide_width = int(z.size.x / detail); p.subdivide_depth = int(z.size.y / detail)
	m.mesh = p; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 3.0
	add_child(m); m.position = Vector3(z.get_center().x, y, z.get_center().y)
	if z.size.x > 400.0:
		# grande mer : une nappe fine autour du jeu, une nappe lointaine
		p.size = Vector2(260, 260); p.subdivide_width = 259; p.subdivide_depth = 259; m.set_meta("suit", true)
		var g := MeshInstance3D.new(); var a := ArrayMesh.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var R := [130.0, 260.0, 520.0, 1200.0, 3000.0, 9000.0]
		for k in R.size() - 1:
			for i in 48:
				var q := func(r: float, j: int) -> Vector3:
					var u := Vector2(cos(j * TAU / 48.0), sin(j * TAU / 48.0)); var e := r / maxf(absf(u.x), absf(u.y)) if r < 131.0 else r * 1.2
					return Vector3(u.x * e, 0, u.y * e)
				for v in [q.call(R[k], i), q.call(R[k + 1], i), q.call(R[k + 1], i + 1), q.call(R[k], i), q.call(R[k + 1], i + 1), q.call(R[k], i + 1)]: st.set_normal(Vector3.UP); st.add_vertex(v)
		st.index(); st.commit(a); g.mesh = a; g.material_override = mat; g.cast_shadow = m.cast_shadow; add_child(g); g.position.y = y - 0.02; g.set_meta("suit", true)

const W := [[0.80, 0.60, 23.0, 0.34, 1.63], [-0.32, 0.947, 13.0, 0.17, 2.17], [0.98, -0.199, 7.3, 0.085, 2.90], [0.45, 0.893, 4.1, 0.045, 3.87]]
func hauteur(p: Vector3) -> float:
	if houle < 0.001: return niveau
	var x := p.x; var z := p.z; var y := 0.0
	for tour in 2:
		var ox := 0.0; var oz := 0.0; y = 0.0
		for w in W:
			var f: float = TAU / w[2] * (w[0] * x + w[1] * z) - w[4] * t
			ox += w[0] * w[3] * houle * cos(f); oz += w[1] * w[3] * houle * cos(f); y += w[3] * houle * sin(f)
		x = p.x - ox; z = p.z - oz
	return niveau + y

func dans_zone(p: Vector3) -> bool: return zone.has_point(Vector2(p.x, p.z))

func profondeur(p: Vector3) -> float: return hauteur(p) - p.y if dans_zone(p) else -99.0

func rond(p: Vector3, f: float) -> void:
	var pire := 0
	for i in 12:
		if ronds[i].w <= 0.0: pire = i; break
		if ronds[i].z > ronds[pire].z: pire = i
	ronds[pire] = Vector4(p.x, p.z, 0.0, f)

func plouf(p: Vector3, v: float, m: float) -> void:
	# v : vitesse d'entree, m : masse qui entre
	var f := clampf(v * sqrt(m) / 34.0, 0.05, 1.0)
	var y := hauteur(p); var o := Vector3(p.x, y, p.z)
	rond(o, clampf(f * 1.3, 0.12, 1.0))
	if f > 0.16: Sons.joue("plouf", o, clampf(f * 1.3, 0.2, 1.0), clampf(1.35 - f * 0.55, 0.7, 1.3))
	else: Sons.joue("clapot", o, 0.25 + f)
	if tex_goutte == null: tex_goutte = load("res://assets/textures/gerbe.png")
	for k in (2 if f > 0.2 else 1):
		var c := CPUParticles3D.new()
		c.one_shot = true; c.explosiveness = 0.93; c.amount = int(lerpf(12, 90 if Reglages.qualite > 0 else 40, f)) if k == 0 else int(14 + 20 * f); c.lifetime = lerpf(0.7, 1.35, f)
		c.direction = Vector3.UP; c.spread = 24.0 if k == 0 else 58.0; c.initial_velocity_min = 0.8 + f * 1.2; c.initial_velocity_max = 2.2 + f * (7.5 if k == 0 else 3.6)
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; c.emission_ring_axis = Vector3.UP; c.emission_ring_radius = 0.12 + f * 0.42; c.emission_ring_inner_radius = 0.04; c.emission_ring_height = 0.05
		c.gravity = Vector3(0, -9.8, 0); c.damping_min = 0.2; c.damping_max = 1.2
		var cv := Curve.new(); cv.add_point(Vector2(0, 0.35)); cv.add_point(Vector2(0.35, 1.0)); cv.add_point(Vector2(1, 0.55)); c.scale_amount_curve = cv
		var q := QuadMesh.new(); var ta := lerpf(0.06, 0.34, f) if k == 0 else lerpf(0.05, 0.11, f); q.size = Vector2(ta, ta * (1.9 if k == 0 else 1.0))
		var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_texture = tex_goutte; mt.albedo_color = Color(0.9, 0.95, 0.97, 0.62 if k == 0 else 0.9); mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mt.billboard_keep_scale = true; mt.roughness = 0.2
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; mt.vertex_color_use_as_albedo = true; mt.proximity_fade_enabled = true; mt.proximity_fade_distance = 0.08
		var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); c.color_ramp = gr
		q.material = mt; c.mesh = q; c.angle_min = -40; c.angle_max = 40
		add_child(c); c.global_position = o; c.emitting = true; c.finished.connect(c.queue_free)

func _physics_process(dt: float) -> void:
	t += dt
	for i in 12:
		if ronds[i].w > 0.0:
			ronds[i].z += dt
			if ronds[i].z > 4.5: ronds[i] = Vector4.ZERO
	for p: Perso in get_tree().get_nodes_in_group("persos"):
		if p.etat in [Perso.E.CHUTE, Perso.E.TREBUCHE]:
			var sous := 0
			for m: Membre in p.membres.values(): if corps(m, dt, p): sous += 1
			p.immerge = float(sous) / p.membres.size()
			if sous > 3: p.mouille = 1.0
		else:
			p.immerge = clampf(profondeur(p.global_position) / 1.8, 0.0, 1.0)
			if p.immerge > 0.12:
				p.mouille = maxf(p.mouille, minf(1.0, p.immerge * 1.5))
				if p.vit > 0.4 and randf() < dt * p.vit * 1.6: plouf(p.global_position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), 1.2 + p.vit * 0.4, 2.0)
	for o in get_tree().get_nodes_in_group("flottants"): if o is Objet and not o.freeze and not o.porte: objet(o, dt)
	for f in flotteurs:
		var n: Node3D = f[0]; var T: Transform3D = f[1]; var a: Vector3 = T.basis.z * float(f[2]); var b: Vector3 = T.basis.x * float(f[3])
		var y1 := hauteur(T.origin + a); var y2 := hauteur(T.origin - a); var y3 := hauteur(T.origin + b); var y4 := hauteur(T.origin - b)
		var zz := (a * 2.0 + Vector3.UP * (y1 - y2) * 0.8).normalized(); var xx := (b * 2.0 + Vector3.UP * (y3 - y4) * 0.7).normalized()
		var yy := zz.cross(xx).normalized()
		var but := Transform3D(Basis(yy.cross(zz).normalized(), yy, zz), Vector3(T.origin.x, (y1 + y2 + y3 + y4) * 0.25 + T.origin.y - niveau, T.origin.z))
		n.global_transform = n.global_transform.interpolate_with(but, 1.0 - exp(-dt * 3.0))

func corps(m: Membre, dt: float, p: Perso) -> bool:
	var x := m.global_position
	var d := profondeur(x)
	var id := m.get_instance_id()
	var da: float = avant.get(id, d)
	avant[id] = d
	if d < -0.25: return false
	var v := m.linear_velocity
	if da <= 0.0 and d > 0.0 and v.y < -0.9 and t > float(pause_pl.get(id, 0.0)):
		pause_pl[id] = t + 0.35
		plouf(x, -v.y, m.mass)
		if m.nom == "spine_03" and v.length() > 12.5: p.choc_eau(v.length(), absf(m.global_basis.y.normalized().y))
	var r := 0.09 if m.mass < 6.0 else 0.13
	var k := clampf(d / (2.0 * r) + 0.5, 0.0, 1.0)
	if k <= 0.0: return false
	# le buste plein d'air flotte, les jambes coulent un peu ; un noye flotte a peine
	var porte := 1.16 if m.nom in ["spine_03", "head"] else 1.05 if m.nom in ["spine_02", "pelvis"] else 0.97
	if p.mort: porte = lerpf(porte, 1.0, 0.65)
	m.apply_central_force(Vector3.UP * m.mass * 9.81 * porte * k)
	var s := 1.5 + v.length() * (1.0 if m.mass > 5.0 else 2.1)
	m.apply_central_force(-v * m.mass * minf(s * k, 0.45 / dt))
	m.apply_torque(-m.angular_velocity * float(m.get_meta("ip")) * 7.0 * k)
	return d > 0.0

func objet(o: Objet, dt: float) -> void:
	var x := o.global_position
	if not dans_zone(x) or x.y - 2.0 > niveau + houle: return
	var ta: Vector3 = o.taille_objet()
	if x.y - ta.length() * 0.5 > hauteur(x): avant[o.get_instance_id()] = -1.0; return
	var dens: float = SPEC.get(o.type, DENS.get(o.matiere, 0.8))
	var id := o.get_instance_id()
	var d0 := profondeur(x); var da: float = avant.get(id, d0); avant[id] = d0
	var v := o.linear_velocity
	if da <= 0.0 and d0 > 0.0 and v.y < -1.2 and t > float(pause_pl.get(id, 0.0)): pause_pl[id] = t + 0.5; plouf(x, -v.y, o.mass)
	# poussee en huit points : il se redresse, roule et tangue tout seul
	var tot := 0.0
	for i in 8:
		var l := Vector3((i & 1) - 0.5, ((i >> 1) & 1) - 0.5, (i >> 2) - 0.5) * ta * 0.8
		var g := o.global_basis * l
		var d := profondeur(x + g)
		var k := clampf(d / maxf(0.12, minf(ta.x, minf(ta.y, ta.z)) * 0.5) + 0.5, 0.0, 1.0)
		if k <= 0.0: continue
		tot += k / 8.0
		var vp := v + o.angular_velocity.cross(g)
		o.apply_force((Vector3.UP * 9.81 / dens - vp * minf(2.2 + vp.length() * 1.6, 0.4 / dt)) * o.mass * k / 8.0, g)
	if tot > 0.0: o.apply_torque(-o.angular_velocity * o.mass * ta.length_squared() * 0.05 * tot); o.sleeping = false

func _process(_dt: float) -> void:
	mat.set_shader_parameter("temps", t); mat.set_shader_parameter("ronds", ronds)
	var c := get_viewport().get_camera_3d()
	if not c: return
	for m in get_children():
		if m.has_meta("suit"): m.position.x = snappedf(c.global_position.x, 1.0); m.position.z = snappedf(c.global_position.z, 1.0)
