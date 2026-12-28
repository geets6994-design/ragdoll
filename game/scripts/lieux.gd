class_name Lieux
## Les maps construites avec de vrais modeles : piscine, usine, falaise, rue de nuit.

static func modele(m: Node3D, n: String, t: Transform3D, solide := "", couche := 1, sans := []) -> Node3D:
	var sc: Node3D = load("res://assets/modeles/%s.glb" % n).instantiate()
	m.add_child(sc); sc.transform = t
	for x: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		x.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		for s in x.mesh.get_surface_count():
			var mt := x.mesh.surface_get_material(s) as StandardMaterial3D
			if mt: mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if solide != "" and not sans.any(func(q): return String(x.name).begins_with(q)):
			var b := StaticBody3D.new(); b.collision_layer = couche; b.collision_mask = 0; b.set_meta("matiere", solide)
			var c := CollisionShape3D.new(); c.shape = x.mesh.create_trimesh_shape(); (c.shape as ConcavePolygonShape3D).backface_collision = true
			b.add_child(c); x.add_child(b)
	return sc

static func mat_de(sc: Node3D, debut: String, f: Callable) -> void:
	for x: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		if String(x.name).begins_with(debut):
			for s in x.mesh.get_surface_count():
				var mt: StandardMaterial3D = (x.mesh.surface_get_material(s) as StandardMaterial3D).duplicate()
				var r = f.call(mt)
				x.set_surface_override_material(s, r if r is Material else mt)

static func sonde(m: Node3D, c: Vector3, t: Vector3, dedans := false) -> ReflectionProbe:
	var p := ReflectionProbe.new(); p.position = c; p.size = t; p.box_projection = dedans; p.interior = dedans; p.enable_shadows = Reglages.qualite > 0
	p.intensity = 1.0; p.max_distance = 220.0; p.blend_distance = 1.5
	if dedans:
		var e: Environment = (m as Monde).env
		p.ambient_mode = ReflectionProbe.AMBIENT_COLOR; p.ambient_color = e.ambient_light_color; p.ambient_color_energy = e.ambient_light_energy
	m.add_child(p); return p

static func sol(m: Monde, taille: Vector2, y: float, tex: String, rep: float, matiere: String, c := Vector3.ZERO) -> MeshInstance3D:
	var x := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = taille; x.mesh = p; x.position = c + Vector3.UP * y
	var mt := StandardMaterial3D.new(); mt.albedo_texture = Matieres.tex(tex, "diff"); mt.normal_enabled = true; mt.normal_texture = Matieres.tex(tex, "nor")
	var arm := Matieres.tex(tex, "arm")
	if arm: mt.roughness_texture = arm; mt.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; mt.ao_enabled = true; mt.ao_texture = arm; mt.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mt.uv1_triplanar = true; mt.uv1_world_triplanar = true; mt.uv1_scale = Vector3.ONE / rep; mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	x.material_override = mt; m.add_child(x)
	var b := m.corps_fixe(matiere); m.bloc(b, c + Vector3(0, y - 0.5, 0), Vector3(taille.x, 1.0, taille.y))
	return x

# ------------------------------------------------------------------ piscine olympique
static func piscine(m: Monde) -> void:
	m.lumiere(Vector3(-34, 62, 0), 4.2, Color(1.0, 0.95, 0.86))
	m.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; m.env.ambient_light_color = Color(0.72, 0.84, 0.88); m.env.ambient_light_energy = 0.95
	m.env.tonemap_exposure = 1.0
	var sc := modele(m, "piscine", Transform3D(), "beton", 1, ["_023", "_024", "_025", "material_0", "light", "clock"])
	var carreau: Shader = load("res://scripts/carrelage.gdshader")
	for x: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		var n := String(x.name)
		if n.begins_with("tiles"):
			for s in x.mesh.get_surface_count():
				var o: StandardMaterial3D = x.mesh.surface_get_material(s)
				var mt := ShaderMaterial.new(); mt.shader = carreau
				mt.set_shader_parameter("couleur", o.albedo_texture); mt.set_shader_parameter("teinte", o.albedo_color); mt.set_shader_parameter("a_tex", o.albedo_texture != null)
				mt.set_shader_parameter("niveau", -0.32); x.set_surface_override_material(s, mt); m.anime.append(mt)
		elif n.begins_with("glass") or n.begins_with("window"):
			x.material_override = Matieres.verre(); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif n.begins_with("ceiling"): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		elif n.begins_with("light"):
			var l := StandardMaterial3D.new(); l.emission_enabled = true; l.emission = Color(1.0, 0.93, 0.78); l.emission_energy_multiplier = 3.0; x.material_override = l
		elif n.begins_with("silver"):
			var a := StandardMaterial3D.new(); a.metallic = 1.0; a.roughness = 0.22; a.albedo_color = Color(0.78, 0.8, 0.82); x.material_override = a
	m.eau = Eau.new(); m.add_child(m.eau)
	m.eau.surface(Rect2(-9.95, -15.9, 20.4, 31.9), -0.32, 0.0, 0.30, 0.25, Color(0.05, 0.40, 0.46), Vector3(0.17, 0.04, 0.026))
	sonde(m, Vector3(0, 3.0, 0), Vector3(27, 20, 50), true)
	for z in [-14.0, -4.0, 6.0]:
		for s in [-1.0, 1.0]:
			var l := OmniLight3D.new(); l.position = Vector3(s * 8.6 + 0.2, -2.2, z); l.light_color = Color(0.55, 0.92, 1.0); l.light_energy = 1.3; l.omni_range = 7.5; l.light_specular = 0.2; m.add_child(l)
	for z in [-16.0, -6.0, 4.0, 14.0]:
		var l := OmniLight3D.new(); l.position = Vector3(3, 8.5, z); l.light_color = Color(0.9, 0.96, 1.0); l.light_energy = 1.4; l.omni_range = 17.0; l.light_specular = 0.3; m.add_child(l)
	m.depart = Vector3(6.5, 0.45, -18.6); m.cap_depart = 0.0

# ------------------------------------------------------------------ usine abandonnee
static func usine(m: Monde) -> void:
	m.depart = Vector3(3.0, 0.05, 1.5); m.cap_depart = -PI * 0.5
	m.lumiere(Vector3(-27, 164, 0), 4.6, Color(1.0, 0.85, 0.66))
	var e := m.env
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.78, 0.74); e.ambient_light_energy = 1.25; e.tonemap_exposure = 1.2
	e.volumetric_fog_density = 0.028; e.volumetric_fog_length = 45.0; e.volumetric_fog_ambient_inject = 0.15; e.volumetric_fog_anisotropy = 0.62
	var sc := modele(m, "usine", Transform3D(), "beton", 1, ["cable", "lampe", "gravas", "TexturesCom", "Material", "toiture", "fenetre"])
	for x: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		var n := String(x.name)
		if n.begins_with("toiture"): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if n.begins_with("fenetre"): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sol(m, Vector2(120, 120), -0.06, "forrest_ground_01", 5.0, "herbe")
	var b := m.corps_fixe("beton"); m.bloc(b, Vector3(-4.4, -0.5, 0), Vector3(34, 1.0, 14))
	m.decor("usine_plus")
	sonde(m, Vector3(-5, 2.6, 0), Vector3(36, 8, 15), true)
	for x in [-14.0, -8.5, -3.0]:
		var l := SpotLight3D.new(); l.position = Vector3(x, 3.6, -2.2); l.rotation_degrees.x = -90; l.spot_range = 8; l.spot_angle = 55; l.light_energy = 3.0; l.light_color = Color(1.0, 0.78, 0.5); l.shadow_enabled = Reglages.qualite > 1; m.add_child(l)
	for q in [["baril", -11.0, 3.4, 0, 20], ["baril", -10.2, 3.9, 0, 80], ["fut", -11.6, 4.3, 0, 0], ["fut", -9.4, 3.2, 0, 50], ["bonbonne", -8.6, 4.2, 0, 0], ["jerrican", -8.0, 3.8, 0, 30], ["jerrican", -7.7, 4.3, 0, 100],
			["sac_ciment", 1.2, 4.0, 0, 0], ["sac_ciment", 1.3, 4.0, 0.17, 8], ["sac_ciment", 1.15, 4.05, 0.34, -6], ["sac_ciment", 2.1, 4.1, 0, 90], ["chariot_atelier", -4.0, -2.6, 0, 20], ["boite_outils", -5.6, -2.0, 0, 40], ["caisse_mil", -15.6, 2.6, 0, 10], ["caisse_mil", -15.5, 2.6, 0.45, 25], ["grande_caisse", -14.0, 3.6, 0, -12],
			["chaise", -1.4, -1.6, 0, 200], ["table", -2.4, -2.9, 0, 4], ["bouteille", -2.2, -2.8, 0.57, 0], ["bouteille", -2.6, -3.0, 0.57, 0], ["bouteille", -2.75, -2.7, 0.57, 0], ["pneu", 5.4, 2.6, 0, 0], ["pneu", 5.4, 2.6, 0.17, 40], ["echelle", 7.4, 4.6, 0, 80], ["tele", -6.8, 3.0, 0, 200], ["pistolet", -2.0, -3.1, 0.6, 30], ["masse", -5.0, 3.6, 0.1, 0], ["canape", -17.4, -3.0, 0, 90], ["etagere", -19.6, 0.5, 0, 90], ["panneau", 4.6, -1.6, 0, 60]]:
		var o := m.pose(q[0], q[1], q[2], q[3], q[4], false, Vector3(90, 0, 0) if q[0] in ["pneu", "masse", "pistolet"] else Vector3.ZERO)
		if q[0] == "pistolet": o.position.y = 0.575
	for i in 3:
		var v := m.pose("vitre", -12.0 + i * 1.56, -0.4, 0, 0, true); v.position.y = 1.12
	modele(m, "chariot", Transform3D(Basis(Vector3.UP, 2.4), Vector3(-16.5, 0, -0.6)), "metal")
	modele(m, "epave", Transform3D(Basis(Vector3.UP, 0.7), Vector3(9.5, -0.05, -2.0)), "voiture")
	modele(m, "worn_metal_rack", Transform3D(Basis(Vector3.UP, PI), Vector3(-20.6, 0, 4.0)), "metal")
	modele(m, "portable_generator", Transform3D(Basis(Vector3.UP, 0.4), Vector3(-6.4, 0, 4.6)), "metal")
	sac_de_frappe(m, Vector3(-9.0, 3.4, 0.6))

static func sac_de_frappe(m: Monde, p: Vector3) -> void:
	# vrai pendule : 32 kg au bout d'une chaine
	var r := RigidBody3D.new(); r.mass = 32.0; r.collision_layer = 2; r.collision_mask = 47; r.angular_damp = 0.7; r.set_meta("matiere", "tissu"); r.continuous_cd = true
	var c := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = 0.2; cs.height = 1.25; c.shape = cs; c.position.y = 0.66; r.add_child(c)
	m.add_child(r); r.position = p - Vector3.UP * 1.9
	var x := modele(r, "sac_frappe", Transform3D())
	x.position = Vector3.ZERO
	var j := PinJoint3D.new(); m.add_child(j); j.position = p; j.node_b = j.get_path_to(r)

# ------------------------------------------------------------------ falaise au bord de la mer
static func falaise(m: Monde) -> void:
	m.ciel = "ciel_soir"; m.depart = Vector3(-1.0, 12.4, -9.0); m.cap_depart = 0.0
	m.lumiere(Vector3(-11, -38.5, 0), 3.4, Color(1.0, 0.72, 0.46))
	var e := m.env
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 1.0; e.ambient_light_sky_contribution = 1.0; e.tonemap_exposure = 1.0
	e.fog_enabled = true; e.fog_light_color = Color(0.82, 0.62, 0.5); e.fog_density = 0.0011; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = 0.55; e.fog_sun_scatter = 0.25
	m.eau = Eau.new(); m.add_child(m.eau)
	m.eau.surface(Rect2(-900, -14, 1800, 1500), 0.0, 1.0, 0.62, 1.0, Color(0.015, 0.085, 0.10), Vector3(0.42, 0.13, 0.10))
	# la cote : parois scannees, bout a bout, en arc
	var U := Vector3.UP
	for q in [["coastal_cliff_04", Vector3(-3, 1.6, -1.5), 0.0, 1.05], ["coastal_cliff_02", Vector3(-55, 1.4, 4.0), 0.22, 1.12], ["coastal_cliff_01", Vector3(64, 1.3, 5.0), -0.2, 1.1], ["coastal_cliff_01", Vector3(-128, 0.5, 20), 0.35, 1.25], ["coastal_cliff_04", Vector3(146, 0.6, 30), -0.42, 1.2],
			["coastal_cliff_04", Vector3(-3, -6.0, -3.4), 0.0, 1.05], ["coastal_cliff_02", Vector3(-55, -6.2, 2.2), 0.22, 1.12], ["coastal_cliff_01", Vector3(64, -6.3, 3.2), -0.2, 1.1], ["coastal_cliff_01", Vector3(-128, -8.5, 17), 0.35, 1.25], ["coastal_cliff_04", Vector3(146, -8.4, 27), -0.42, 1.2]]:
		modele(m, q[0], Transform3D(Basis(U, q[2]).scaled(U * 0 + Vector3.ONE * q[3]), q[1]), "beton")
	for q in [["coast_rocks_01", Vector3(-52, -0.7, 20), 0.4, 1.0], ["coast_rocks_03", Vector3(24, -4.5, 13), 2.2, 1.0], ["coast_rocks_02", Vector3(60, -1.4, 26), 1.1, 1.2], ["coast_rocks_05", Vector3(-19.0, 0.1, 9.0), 0.6, 1.1], ["coast_land_rocks_02", Vector3(13.5, 11.8, -13.0), 0.9, 1.0], ["coast_rocks_05", Vector3(-18.5, 11.9, -9.5), 2.0, 0.9]]:
		modele(m, q[0], Transform3D(Basis(U, q[2]).scaled(Vector3.ONE * q[3]), q[1]), "beton")
	# le plateau herbeux
	var br := FastNoiseLite.new(); br.seed = 3; br.frequency = 0.02; br.fractal_octaves = 3
	var h := func(x: float, z: float) -> float: return 12.0 + br.get_noise_2d(x, z) * 1.3 * smoothstep(-7.0, -30.0, z) + smoothstep(-20.0, -150.0, z) * 22.0 * (0.6 + br.get_noise_2d(x * 0.4, z * 0.4)) - smoothstep(-6.5, -3.0, z) * 0.5
	var NX := 121; var NZ := 61; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	for j in NZ:
		for i in NX:
			var x := (i - 60) * 5.0; var z := -3.4 - pow(j / 60.0, 1.8) * 260.0 + 0.00055 * x * x * (1.0 - j / 60.0); var y: float = h.call(x, z)
			var n := Vector3(h.call(x - 1, z) - h.call(x + 1, z), 2.0, h.call(x, z - 1) - h.call(x, z + 1)).normalized()
			st.set_normal(n); st.set_uv(Vector2(x, z) / 5.0); st.add_vertex(Vector3(x, y, z)); pts.append(Vector3(x, y, z))
	for j in NZ - 1:
		for i in NX - 1:
			var a := j * NX + i
			for q in [a, a + NX, a + 1, a + 1, a + NX, a + NX + 1]: st.add_index(q)
	st.generate_tangents()
	var g := MeshInstance3D.new(); g.mesh = st.commit(); m.add_child(g)
	var mt := StandardMaterial3D.new(); mt.albedo_texture = Matieres.tex("aerial_grass_rock", "diff"); mt.normal_enabled = true; mt.normal_texture = Matieres.tex("aerial_grass_rock", "nor"); mt.roughness = 0.95; mt.albedo_color = Color(0.8, 0.9, 0.62); mt.uv1_scale = Vector3(0.4, 0.4, 1); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	g.material_override = mt
	var b := m.corps_fixe("herbe"); var cs := CollisionShape3D.new(); cs.shape = g.mesh.create_trimesh_shape(); cs.shape.backface_collision = true; b.add_child(cs)
	arbres(m, func(al: RandomNumberGenerator) -> Vector3:
		var x := al.randf_range(-230, 230); var z := al.randf_range(-200, -26); return Vector3(x, h.call(x, z) - 0.25, z), 420, 9)
	herbes(m, func(al: RandomNumberGenerator) -> Vector3:
		var x := al.randf_range(-34, 34); var z := al.randf_range(-34, -5.5); return Vector3(x, h.call(x, z), z), [0, 3500, 9000][Reglages.qualite])
	var fp := Node3D.new(); m.add_child(fp)
	var av := m.get_child_count(); m.decor("falaise_plus")
	for i in range(av, m.get_child_count()): (m.get_child(i) as Node3D).position += Vector3(0, 11.62, -4.2)
	# jetee au pied de la falaise
	for i in 7:
		modele(m, "jetee_%d" % (1 + i % 4), Transform3D(Basis(U, PI if i % 2 else 0.0), Vector3(30, -2.05, 9.0 + i * 3.2)), "bois")
	m.pose("caisse", 30.4, 14.0, 1.3, 12); m.pose("bouee", 29.4, 18.0, 1.3, 0, false, Vector3(90, 0, 0))
	for q in [["barque", Vector3(26.6, -0.3, 17), 1.9, 2.0, 0.8], ["chalutier", Vector3(37.0, -1.15, 25), 0.3, 4.0, 1.6]]:
		var a := AnimatableBody3D.new(); a.sync_to_physics = false; a.collision_layer = 1; a.collision_mask = 0; a.set_meta("matiere", "bois"); m.add_child(a)
		var n := modele(a, q[0], Transform3D()); a.transform = Transform3D(Basis(U, q[2]), q[1])
		for x: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var c := CollisionShape3D.new(); c.shape = x.mesh.create_trimesh_shape(); c.shape.backface_collision = true; a.add_child(c)
		m.eau.flotteurs.append([a, a.transform, q[3], q[4]])
	for q in [["balise", -8.0, 34.0], ["bouee", 3.0, 16.0], ["bouee", -4.0, 20.0], ["gilet", 6.0, 18.0], ["fut", -12.0, 24.0], ["fut", 9.0, 28.0], ["caisse", 2.0, 24.0], ["canard", -1.0, 14.0]]:
		m.pose(q[0], q[1], q[2], 0.6, randf() * 360).sleeping = false
	for q in [["table_pique_nique", 8.0, -10.0, 15], ["chaise_plastique", -7.5, -9.0, 200], ["chaise_plastique", -9.0, -10.2, 160], ["ballon", 1.5, -7.0, 0], ["gilet", 5.0, -7.5, 0], ["bouee", 6.0, -6.6, 0], ["fauteuil_roulant", -3.2, -10.5, 180], ["canape", 3.4, -12.6, 180], ["pneu", -11.5, -11.5, 0]]:
		m.pose(q[0], q[1], q[2], float(h.call(q[1], q[2])) + 0.12, q[3])

static func arbres(m: Node3D, ou: Callable, nb: int, graine: int, grand := 1.0) -> void:
	# vrais sapins photographies : trois plans croises par arbre
	for k in 2:
		var t: Texture2D = load("res://assets/textures/arbre_%d.png" % k); var r := float(t.get_width()) / t.get_height(); var H: float = [18.9, 14.0][k] * grand
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for a in 3:
			var u := Vector3(cos(a * PI / 3.0), 0, sin(a * PI / 3.0)) * H * r * 0.5
			for v in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
				st.set_uv(Vector2(v[0] * 0.5 + 0.5, 1.0 - v[1])); st.set_normal((Vector3.UP * 1.1 + u.normalized() * v[0] * 0.7).normalized()); st.add_vertex(u * v[0] + Vector3.UP * H * v[1])
		var me := st.commit(); var mt := StandardMaterial3D.new(); mt.albedo_texture = t; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mt.alpha_scissor_threshold = 0.38; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 1.0; mt.metallic_specular = 0.1
		mt.backlight_enabled = true; mt.backlight = Color(0.12, 0.14, 0.05); me.surface_set_material(0, mt)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = nb / 2
		var al := RandomNumberGenerator.new(); al.seed = graine + k
		for i in mm.instance_count:
			var p: Vector3 = ou.call(al); var e := al.randf_range(0.65, 1.25)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, al.randf() * TAU).scaled(Vector3(e, e * al.randf_range(0.9, 1.15), e)), p))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; m.add_child(mi)

static func herbes(m: Node3D, ou: Callable, nb: int) -> void:
	if nb <= 0: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var al := RandomNumberGenerator.new(); al.seed = 4
	for i in 14:
		var a := al.randf() * TAU; var u := Vector3(cos(a), 0, sin(a)); var o := Vector3(al.randf_range(-0.13, 0.13), 0, al.randf_range(-0.13, 0.13)); var H := al.randf_range(0.16, 0.38); var p := Vector3(cos(a + 1.5), 0, sin(a + 1.5)) * H * al.randf_range(0.2, 0.6)
		var c0 := Color(0.13, 0.16, 0.05); var c1 := Color(0.42, 0.44, 0.17)
		for v in [[o - u * 0.008, c0], [o + u * 0.008, c0], [o + Vector3.UP * H * 0.6 + p * 0.4, c0.lerp(c1, 0.6)], [o + u * 0.005 + Vector3.UP * H * 0.55 + p * 0.36, c0.lerp(c1, 0.6)], [o + Vector3.UP * H + p, c1], [o - u * 0.005 + Vector3.UP * H * 0.55 + p * 0.36, c0.lerp(c1, 0.6)]]:
			st.set_color(v[1]); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	var me := st.commit(); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 0.9; mt.backlight_enabled = true; mt.backlight = Color(0.2, 0.22, 0.08); me.surface_set_material(0, mt)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = nb
	for i in nb:
		var p: Vector3 = ou.call(al); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, al.randf() * TAU).scaled(Vector3.ONE * al.randf_range(0.7, 1.5)), p))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(mi)

# ------------------------------------------------------------------ rue de nuit sous la pluie
static func nuit(m: Monde) -> void:
	m.depart = Vector3(-6.0, 0.2, 5.6); m.cap_depart = PI * 0.75
	m.lumiere(Vector3(-58, 40, 0), 0.10, Color(0.6, 0.72, 1.0))
	var e := m.env
	var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.012, 0.016, 0.03); sm.sky_horizon_color = Color(0.07, 0.055, 0.06); sm.ground_bottom_color = Color(0.01, 0.01, 0.012); sm.ground_horizon_color = Color(0.05, 0.045, 0.05); sm.sun_angle_max = 0.0; e.sky.sky_material = sm
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.36, 0.44, 0.62); e.ambient_light_energy = 0.75; e.tonemap_exposure = 1.5
	e.fog_enabled = true; e.fog_light_color = Color(0.10, 0.11, 0.15); e.fog_density = 0.012; e.fog_sky_affect = 0.4
	e.volumetric_fog_density = 0.016; e.volumetric_fog_length = 50.0; e.glow_intensity = 0.8; e.glow_bloom = 0.08; e.glow_hdr_threshold = 0.9
	m.decor("nuit")
	for n in ["asphalte_mouille", "trottoir_mouille"]: m.anime.append(Matieres.de(n))
	var im: Node = load("res://assets/lieux/immeuble.glb").instantiate()
	var kit := {"rdc": m.surface(im, "rdc").mesh, "etage": m.surface(im, "etage").mesh, "corniche": m.surface(im, "corniche").mesh}
	im.free()
	var vm := ShaderMaterial.new(); vm.shader = load("res://scripts/fenetres.gdshader"); m.vitres = vm
	var teintes := [Color(0.6, 0.55, 0.52), Color(0.45, 0.48, 0.52), Color(0.62, 0.45, 0.38), Color(0.5, 0.5, 0.46)]
	for i in 4:
		m.tour(kit, Transform3D(Basis(Vector3.UP, PI), Vector3(-41.5 + i * 25.0 + (6.0 if i > 0 else 0.0), 0, -16.2)), 5 + (i * 2) % 3, teintes[i], false, true)
		m.tour(kit, Transform3D(Basis(), Vector3(-37.5 + i * 25.0, 0, -0.0 + 16.2) + Vector3(0, 0, 0)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 4 + (i * 3) % 4, teintes[(i + 2) % 4], false, true)
	for s in [-1.0, 1.0]: m.tour(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 68.0, 0, 0)), 6, teintes[0], false, false)
	m.tour(kit, Transform3D(Basis(), Vector3(-26, 0, -33.4)), 6, teintes[2], false, false)
	# lampadaires : cone de lumiere dans la pluie
	for i in 6:
		var s := -1.0 if i % 2 else 1.0; var x := -32.0 + i * 13.0
		m.pose("lampadaire", x, s * 5.1, 0.15, 90 if s > 0 else -90, true)
		var l := SpotLight3D.new(); l.position = Vector3(x, 5.0, s * 4.4); l.rotation_degrees.x = -90; l.spot_range = 9.5; l.spot_angle = 58; l.light_energy = 9.0; l.light_color = Color(1.0, 0.70, 0.38); l.light_volumetric_fog_energy = 2.2; l.shadow_enabled = i in [1, 2, 3]; l.shadow_blur = 1.4; m.add_child(l)
		var g := OmniLight3D.new(); g.position = Vector3(x, 4.3, s * 4.9); g.omni_range = 26.0; g.omni_attenuation = 1.6; g.light_energy = 0.5; g.light_specular = 14.0; g.light_size = 0.18; g.light_color = l.light_color; g.light_volumetric_fog_energy = 0.0; m.add_child(g)
	for q in [Vector3(-26.0, 4.6, -10.0), Vector3(-24.5, 4.4, -21.0)]:
		var l := SpotLight3D.new(); l.position = q; l.rotation_degrees = Vector3(-78, 0, 0); l.spot_range = 9.0; l.spot_angle = 62; l.light_energy = 6.0; l.light_color = Color(0.85, 0.92, 1.0); l.light_volumetric_fog_energy = 2.0; l.shadow_enabled = q.z > -12.0; m.add_child(l)
	# enseignes
	neon(m, "HÔTEL", Vector3(-19.0, 6.2, -8.4), 0.0, Color(1.0, 0.12, 0.25), 1.1); neon(m, "BAR", Vector3(8.0, 3.55, -8.35), 0.0, Color(0.1, 0.85, 1.0), 0.8); neon(m, "24 H", Vector3(17.5, 3.5, 8.35), PI, Color(0.3, 1.0, 0.45), 0.7); neon(m, "GARAGE", Vector3(33.0, 3.8, -8.35), 0.0, Color(1.0, 0.55, 0.1), 0.8)
	modele(m, "enseigne", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-8.5, 3.4, -8.3))); lueur(m, Vector3(-8.5, 4.4, -7.4), Color(1.0, 0.3, 0.55), 2.5, 7.0)
	for q in [["voiture", Vector3(14.0, 0, -3.3), PI * 0.5], ["taxi", Vector3(-16.0, 0, 3.3), -PI * 0.5], ["epave", Vector3(-26.0, 0, -18.0), 0.35]]: modele(m, q[0], Transform3D(Basis(Vector3.UP, q[2]), q[1]), "voiture")
	# escalier de secours : on peut y monter
	modele(m, "escalier_secours", Transform3D(Basis(Vector3.UP, 0.0), Vector3(20.0, 0.15, 7.7)), "metal")
	modele(m, "rollershutter_door", Transform3D(Basis(), Vector3(2.0, 0.15, -8.6)).scaled_local(Vector3(2.2, 1.1, 1))); modele(m, "korean_public_payphone_01", Transform3D(Basis(Vector3.UP, 0), Vector3(-2.4, 1.05, -8.45)))
	modele(m, "utility_box_01", Transform3D(Basis(Vector3.UP, PI), Vector3(-11.4, 0.15, 8.2)), "metal"); modele(m, "power_box_01", Transform3D(Basis(Vector3.UP, 0), Vector3(-3.6, 1.4, -8.5)))
	for q in [["poubelle", -4.4, 7.9, 30], ["poubelle", 11.0, -7.9, 80], ["sac_poubelle", -5.2, 8.1, 0], ["sac_poubelle", -5.0, 7.4, 60], ["sac_poubelle", -23.6, -11.0, 60], ["carton", -23.8, -12.0, 10], ["carton", -23.7, -12.8, 40], ["caisse_plastique", -23.0, -10.2, 10], ["barriere_beton", -28.6, -10.6, 80], ["tonneau", -28.8, -13.0, 0], ["chaise_plastique", 9.4, -7.6, 160], ["chaise_plastique", 7.9, -7.7, 200], ["table", 8.6, -7.4, 0], ["bouteille", 8.4, -7.4, 0], ["bouteille", 8.8, -7.3, 0], ["panneau", 6.0, -7.0, 40], ["borne", 2.6, 5.2, 0], ["caddie", 0, 0, 0]]:
		if q[0] == "caddie": continue
		m.pose(q[0], q[1], q[2], (0.15 if absf(q[2]) < 9 else 0.0) + (0.553 if q[0] == "bouteille" else 0.0), q[3], q[0] == "borne")
	# deux voitures qui passent
	for q in [["taxi", -1.0, 2.2, 9.5], ["voiture", 1.0, -2.2, 8.0]]:
		var a := AnimatableBody3D.new(); a.sync_to_physics = false; a.collision_layer = 1; a.collision_mask = 0; a.set_meta("matiere", "voiture"); m.add_child(a)
		modele(a, q[0], Transform3D(Basis(Vector3.UP, 0.0), Vector3.ZERO))
		var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(1.85, 0.75, 4.7); c.shape = bx; c.position.y = 0.6; a.add_child(c)
		var c2 := CollisionShape3D.new(); var b2 := BoxShape3D.new(); b2.size = Vector3(1.5, 0.6, 2.3); c2.shape = b2; c2.position = Vector3(0, 1.2, -0.1); a.add_child(c2)
		for s in [-1.0, 1.0]:
			var l := SpotLight3D.new(); l.position = Vector3(s * 0.62, 0.68, 2.3); l.rotation_degrees = Vector3(-4, 180, 0); l.spot_range = 24; l.spot_angle = 26; l.light_energy = 7.0; l.light_color = Color(1.0, 0.95, 0.84); l.light_volumetric_fog_energy = 1.6; a.add_child(l)
			var r := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.07; sp.height = 0.14; r.mesh = sp; var mr := StandardMaterial3D.new(); mr.emission_enabled = true; mr.emission = Color(1.0, 0.04, 0.02); mr.emission_energy_multiplier = 5.0; r.material_override = mr; r.position = Vector3(s * 0.7, 0.75, -2.36); a.add_child(r)
		a.position = Vector3(-55.0 * q[1], 0.0, q[2]); a.rotation.y = PI * 0.5 * q[1]
		m.circule.append({"n": a, "sens": q[1], "v": q[3], "va": q[3], "att": 0.0})
	pluie(m)
	sonde(m, Vector3(-6, 3.0, 0), Vector3(50, 24, 34), true); sonde(m, Vector3(30, 3.0, 0), Vector3(40, 24, 34), true)

static func neon(m: Node3D, t: String, p: Vector3, ry: float, c: Color, h: float) -> void:
	var x := MeshInstance3D.new(); var tm := TextMesh.new(); tm.text = t; tm.font = load("res://assets/polices/barlow-700.ttf"); tm.font_size = 64; tm.pixel_size = h / 64.0; tm.depth = 0.05
	x.mesh = tm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color.BLACK; mt.emission_enabled = true; mt.emission = c; mt.emission_energy_multiplier = 2.4; x.material_override = mt; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(x); x.position = p; x.rotation.y = ry
	lueur(m, p + Basis(Vector3.UP, ry) * Vector3(0, -0.2, 1.1), c, 2.6, 8.0)

static func lueur(m: Node3D, p: Vector3, c: Color, e: float, r: float) -> void:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; l.light_volumetric_fog_energy = 0.35; l.light_specular = 5.0; l.light_size = 0.12; m.add_child(l); l.position = p

static func pluie(m: Monde) -> void:
	var c := GPUParticles3D.new(); c.amount = [900, 2600, 5000][Reglages.qualite]; c.lifetime = 0.95; c.preprocess = 1.0; c.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 26, 32))
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(14, 0.5, 14); pm.direction = Vector3(0.06, -1, 0.03); pm.spread = 1.5; pm.initial_velocity_min = 11.0; pm.initial_velocity_max = 13.5; pm.gravity = Vector3.ZERO; pm.particle_flag_align_y = true
	c.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.007, 0.30); var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(0.75, 0.82, 0.95, 0.20); mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; mt.billboard_keep_scale = true; mt.roughness = 0.1; mt.vertex_color_use_as_albedo = false; q.material = mt; c.draw_pass_1 = q
	c.name = "Pluie"; m.add_child(c); c.position = Vector3(0, 11, 0); m.set_meta("pluie", c)

static func roule(m: Monde, q: Dictionary, dt: float) -> void:
	# elles freinent mal sous la pluie : si tu traverses, elles te prennent
	var a: AnimatableBody3D = q.n
	if m.has_meta("pluie"):
		var cc := m.get_viewport().get_camera_3d()
		if cc: (m.get_meta("pluie") as Node3D).global_position = Vector3(cc.global_position.x, maxf(cc.global_position.y + 6.0, 10.0), cc.global_position.z)
	if q.att > 0.0: q.att -= dt; return
	var u := Vector3(q.sens, 0, 0); var v: float = q.v
	for p: Perso in m.get_tree().get_nodes_in_group("persos"):
		var d := p.centre() - a.position; var l := d.dot(u)
		if absf(d.z) < 1.35 and l > 0.0 and l < 9.0: v = q.va * 0.72
		if p.etat == Perso.E.DEBOUT and absf(d.z) < 1.15 and absf(l) < 2.6: p.percute(u * v + Vector3.UP * 1.2, 1800.0, p.global_position + Vector3.UP * 0.6); Sons.joue("voiture", p.centre(), 1.0); Sons.joue("pneu", a.position, 0.8)
	a.position += u * v * dt
	a.constant_linear_velocity = u * v
	if a.position.x * q.sens > 58.0:
		a.position.x = -58.0 * q.sens; q.att = randf_range(2.0, 7.0)
	if absf(a.position.x) < 12.0 and not q.get("bruit", false): q["bruit"] = true; Sons.joue("passage", a.position, 0.6)
	if absf(a.position.x) > 40.0: q["bruit"] = false
