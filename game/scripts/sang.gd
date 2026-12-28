class_name Sang extends Node3D
## Taches et gouttes, dosees par le niveau de gore (1 = aucune, 2 = un peu, 3 = beaucoup).
var taches: Array[Decal] = []
var tex: Array[Texture2D] = []
var flaque: Decal
var flaque_max := 1.0

func _ready() -> void:
	for i in 3: tex.append(load("res://assets/textures/sang_%d.png" % i))

func tache(p: Vector3, n: Vector3, taille: float, sur: Node3D = null) -> Decal:
	var d := Decal.new()
	d.texture_albedo = tex.pick_random()
	d.size = Vector3(taille, 0.35, taille)
	d.modulate = Color(0.42, 0.02, 0.015)
	d.upper_fade = 0.1; d.lower_fade = 0.1
	d.normal_fade = 0.25
	d.cull_mask = 1 if sur == null else 2
	(sur if sur else self).add_child(d)
	var y := n.normalized()
	var x := y.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	d.global_transform = Transform3D(Basis(x, y, x.cross(y)).rotated(y, randf() * TAU), p)
	d.size.y = 0.3
	taches.append(d)
	var lim := 14 if Reglages.mobile else 60
	while taches.size() > lim:
		var v = taches.pop_front()
		if is_instance_valid(v): v.queue_free()
	return d

func jet(p: Vector3, n: Vector3, v: float) -> void:
	var g := Reglages.gore
	if g < 2: return
	tache(p, n, clampf(v * 0.035, 0.12, 0.5) * (1.8 if g == 3 else 0.9))
	if g < 3 and v < 9.0: return
	particules(p + n * 0.05, n, v, 14 if g == 2 else 46)
	if g == 3:
		var e := get_world_3d().direct_space_state
		for i in (3 if Reglages.mobile else 8):
			var a := p + n * 0.25
			var d := (Vector3(randf_range(-1, 1), randf_range(-1, 0.2), randf_range(-1, 1)) - n * 0.6).normalized()
			var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 1.8, 1))
			if r: tache(r.position, r.normal, randf_range(0.05, 0.22))

func particules(p: Vector3, n: Vector3, v: float, nb: int) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = nb
	c.lifetime = 0.9
	c.direction = n
	c.spread = 65
	c.initial_velocity_min = 0.6
	c.initial_velocity_max = clampf(v * 0.42, 1.5, 6.0)
	c.scale_amount_min = 0.4
	var s := SphereMesh.new()
	s.radius = 0.007; s.height = 0.02; s.radial_segments = 6; s.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.01, 0.01); m.roughness = 0.15
	s.material = m
	c.mesh = s
	add_child(c)
	c.global_position = p
	c.emitting = true
	c.finished.connect(c.queue_free)

func gouttes(p: Vector3, d: Vector3, v: float) -> void:
	# projection sans tache a l'origine ; les taches tombent plus loin
	var e := get_world_3d().direct_space_state
	for i in (2 if Reglages.gore == 2 else 6):
		var u := (d + Vector3(randf_range(-0.5, 0.5), randf_range(-1.4, -0.2), randf_range(-0.5, 0.5))).normalized()
		var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + u * 3.0, 1))
		if r: tache(r.position, r.normal, randf_range(0.05, 0.16))
	particules(p, d, v, 10 if Reglages.gore == 2 else 34)

static func gerbe(ou: Node, p: Vector3, d: Vector3, nb := 34, rouge := 0.0) -> void:
	# sueur et salive qui partent de la bouche au moment du choc
	var c := CPUParticles3D.new()
	c.one_shot = true; c.explosiveness = 0.9; c.amount = nb; c.lifetime = 0.8
	c.direction = d; c.spread = 32; c.initial_velocity_min = 0.6; c.initial_velocity_max = 4.6; c.damping_min = 0.6; c.damping_max = 2.0
	c.scale_amount_min = 0.3; c.scale_amount_max = 1.3; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 0.018
	var s := SphereMesh.new(); s.radius = 0.0032; s.height = 0.009; s.radial_segments = 10; s.rings = 5
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.92, 0.95, 1.0, 0.45).lerp(Color(0.42, 0.01, 0.01, 0.95), rouge); m.roughness = 0.04; m.metallic_specular = 0.9
	s.material = m; c.mesh = s; c.particle_flag_align_y = true
	ou.add_child(c); c.global_position = p; c.emitting = true; c.finished.connect(c.queue_free)

func demarre_flaque(p: Vector3, n: Vector3) -> void:
	if Reglages.gore < 2 or flaque: return
	flaque = tache(p, n, 0.1)
	taches.erase(flaque)
	flaque_max = 0.55 if Reglages.gore == 2 else 1.5

func _process(dt: float) -> void:
	if flaque and flaque.size.x < flaque_max:
		var k := flaque.size.x + dt * 0.12 * (flaque_max - flaque.size.x + 0.1)
		flaque.size = Vector3(k, 0.3, k)

func nettoie_sur(p: Perso) -> void:
	for d in taches:
		if is_instance_valid(d) and p.is_ancestor_of(d): d.queue_free()
	taches = taches.filter(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion())

func nettoie() -> void:
	for d in taches:
		if is_instance_valid(d): d.queue_free()
	taches.clear()
	if flaque: flaque.queue_free(); flaque = null
