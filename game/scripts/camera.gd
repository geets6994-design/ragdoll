class_name CameraJeu extends Node3D
## Camera derriere le personnage, qui evite les murs et accompagne la chute.
var cible: Perso
var cam := Camera3D.new()
var lacet := PI
var tang := -0.18
var dist := 3.3
var point := Vector3.ZERO
var d_act := 3.3
var sec := 0.0
var t := 0.0
var epaule := 0.0        # 0 derriere, 1 par-dessus l'epaule (visee, combat)
var proche := 0.0

func _ready() -> void:
	add_to_group("camera")
	add_child(cam)
	cam.fov = 62; cam.near = 0.06; cam.far = 420
	cam.current = true

func secoue(f: float) -> void: sec = maxf(sec, f)

func tourne(d: Vector2) -> void:
	lacet = wrapf(lacet - d.x, -PI, PI)
	tang = clampf(tang - d.y, -1.35, 0.75)

func recale() -> void:
	lacet = cible.cap + PI; tang = -0.18; point = cible.centre() + Vector3.UP * 0.25; d_act = dist

func _process(dt: float) -> void:
	if not cible: return
	var reel := dt / maxf(Engine.time_scale, 0.05)
	t += reel
	var physique: bool = cible.etat in [Perso.E.CHUTE, Perso.E.TREBUCHE]
	var but := cible.centre() + Vector3.UP * (0.3 if not physique else 0.12)
	var v := cible.vitesse()
	var k := 16.0 if v.length() > 9.0 else 9.0
	point = point.lerp(but, 1.0 - exp(-dt * k)) if point.distance_to(but) < 9.0 else but
	var visee: bool = cible.combat.vise_arme or cible.combat.en_garde
	epaule = lerpf(epaule, 1.0 if visee and not physique else 0.0, 1.0 - exp(-reel * 7.0))
	proche = lerpf(proche, 1.0 if cible.combat.vise_arme and not physique else 0.0, 1.0 - exp(-reel * 9.0))
	var loin := 5.4 if cible.pilote and cible.pilote.phase in ["voile", "ouvre"] else 0.6 if cible.pilote else 0.0
	var voulu := dist * (1.0 - 0.42 * proche - 0.12 * epaule) + loin + clampf((v.length() - 6.0) * 0.07, 0.0, 1.8)
	var b := Basis(Vector3.UP, lacet) * Basis(Vector3.RIGHT, tang)
	var dir := b.z
	point += b.x * 0.0
	var pivot := point + b.x * (0.48 * epaule) + Vector3.UP * 0.16 * epaule
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new(); s.radius = 0.2
	q.shape = s; q.transform.origin = pivot; q.motion = dir * voulu; q.collision_mask = 33
	var r := get_world_3d().direct_space_state.cast_motion(q)
	var libre := voulu * (r[0] if r else 1.0)
	d_act = minf(lerpf(d_act, voulu, 1.0 - exp(-reel * 3.0)), maxf(libre, 0.35))
	cam.global_transform = Transform3D(b, pivot + dir * d_act)
	sec = move_toward(sec, 0.0, reel * 2.4)
	if sec > 0.0:
		cam.rotation += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), sin(t * 53.0 + 2.0)) * 0.022 * sec * sec
	cam.fov = lerpf(cam.fov, 62.0 - 12.0 * proche + clampf(v.length() - 8.0, 0.0, 16.0) * 0.9, 1.0 - exp(-reel * 4.0))
