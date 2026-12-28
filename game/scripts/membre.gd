class_name Membre extends RigidBody3D
## Un segment du corps. Mesure la vitesse reelle de chaque choc.
signal choc(m: Membre, vitesse: float, pos: Vector3, normale: Vector3, contre: Object)
var nom := ""
var os := -1                 # os du squelette
var vers_os := Transform3D() # corps -> os
var parent: Membre
var v_avant := Vector3.ZERO
var w_avant := Vector3.ZERO
var calme := {}
var au_sol := 0.0            # temps depuis le dernier contact
var actif := false
var ignore_pas := 0

func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if not actif: return
	au_sol += s.step
	if ignore_pas > 0:
		ignore_pas -= 1
	else:
		var pire := 0.0
		var pp := Vector3.ZERO
		var nn := Vector3.UP
		var qui: Object = null
		for i in s.get_contact_count():
			var o := s.get_contact_collider_object(i)
			if o is Membre: continue
			au_sol = 0.0
			var p := s.get_contact_collider_position(i)
			var n := s.get_contact_local_normal(i)
			var va := v_avant + w_avant.cross(p - s.transform.origin)
			var vb := Vector3.ZERO
			var part := 1.0
			if o is Objet:
				vb = o.v_avant
				part = o.mass / (o.mass + 14.0)
			var v := absf((va - vb).dot(n)) * part
			if (va - vb).dot(n) > 0.0 : v = 0.0
			if v > pire:
				pire = v; pp = p; nn = n; qui = o
		if pire > 0.9: choc.emit(self, pire, pp, nn, qui)
	v_avant = s.linear_velocity
	w_avant = s.angular_velocity
