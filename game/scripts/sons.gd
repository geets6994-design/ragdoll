extends Node
## Vrais bruitages, tires au hasard dans leur famille.
var banque := {}
var libres: Array[AudioStreamPlayer3D] = []
var plats: Array[AudioStreamPlayer] = []
var dernier := {}
var ambiance: AudioStreamPlayer
var chute: AudioStreamPlayer
var tissu: AudioStreamPlayer

func _ready() -> void:
	for f in ResourceLoader.list_directory("res://assets/sons"):
		if not f.ends_with(".ogg"): continue
		var n: String = f.get_basename()
		var fin := n.substr(n.rfind("_") + 1)
		var c := n.substr(0, n.rfind("_")) if fin.is_valid_int() else n
		if not banque.has(c): banque[c] = []
		banque[c].append(load("res://assets/sons/" + f))
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 5.0
		p.max_distance = 70.0
		p.attenuation_filter_cutoff_hz = 9000
		add_child(p)
		libres.append(p)
	ambiance = AudioStreamPlayer.new()
	add_child(ambiance)
	chute = AudioStreamPlayer.new()
	chute.stream = boucle("chute")
	chute.volume_db = -80
	add_child(chute)
	tissu = AudioStreamPlayer.new(); tissu.stream = boucle("tissu_vent"); add_child(tissu)

func boucle(n: String) -> AudioStream:
	var s: AudioStreamOggVorbis = banque[n][0].duplicate()
	s.loop = true
	return s

var filtre: AudioEffectLowPassFilter
func sous_eau(oui: bool, _nom: String) -> void:
	if not filtre: filtre = AudioEffectLowPassFilter.new(); AudioServer.add_bus_effect(0, filtre)
	filtre.cutoff_hz = 520.0 if oui else 20500.0; filtre.resonance = 0.6 if oui else 0.1
	AudioServer.set_bus_effect_enabled(0, AudioServer.get_bus_effect_count(0) - 1, oui)
	if oui: joue("sous_eau", get_viewport().get_camera_3d().global_position, 0.5)

func ambiance_de(n: String) -> void:
	ambiance.stream = boucle(n)
	ambiance.volume_db = {"vent": -20.0, "avion": -9.0, "air": -16.0}.get(n, -24.0)
	ambiance.play()

func joue(c: String, pos: Vector3, force := 1.0, grave := 1.0) -> void:
	if not banque.has(c) or force < 0.03: return
	var t := Time.get_ticks_msec()
	if t - int(dernier.get(c, -999)) < 45: return
	dernier[c] = t
	var p: AudioStreamPlayer3D = libres.pop_front()
	libres.append(p)
	p.stream = banque[c].pick_random()
	p.global_position = pos
	p.volume_db = linear_to_db(clampf(force, 0.0, 1.0))
	p.pitch_scale = grave * randf_range(0.9, 1.1)
	p.play()

func vent_de_chute(v: float) -> void:
	var g := clampf((v - 6.0) / 18.0, 0.0, 1.0)
	if g > 0.01 and not chute.playing: chute.play()
	elif g <= 0.01 and chute.playing: chute.stop()
	chute.volume_db = linear_to_db(maxf(g * 0.6, 0.0001))
	chute.pitch_scale = 0.8 + g * 0.4

func claque(v: float) -> void:
	# le t-shirt qui claque
	var g := clampf((v - 12.0) / 35.0, 0.0, 1.0)
	if g > 0.01 and not tissu.playing: tissu.play()
	elif g <= 0.01 and tissu.playing: tissu.stop()
	tissu.volume_db = linear_to_db(maxf(g * 0.5, 0.0001)); tissu.pitch_scale = 1.0 + g * 0.7
