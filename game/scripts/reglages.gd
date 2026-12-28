extends Node
## Reglages du joueur, gardes d'une partie a l'autre.
signal change
const F := "user://reglages.cfg"
var chute := 0        # 0 reflexes puis mou, 1 tout mou, 2 muscles tendus
var gore := 2         # 1 a 3
var invincible := false
var qualite := 1      # 0 leger, 1 normal, 2 beau
var volume := 0.9
var sensibilite := 1.0
var secousses := true
var cinema := 1       # 0 jamais, 1 les beaux coups, 2 tous
var mobile := OS.has_feature("mobile")

func _ready() -> void:
	var deck := OS.get_environment("SteamDeck") == "1" or RenderingServer.get_video_adapter_name().to_upper().contains("VANGOGH")
	if mobile: Engine.physics_ticks_per_second = 90
	qualite = 0 if mobile else 1 if deck else 2
	var c := ConfigFile.new()
	if c.load(F) == OK:
		for k in ["chute", "gore", "invincible", "qualite", "volume", "sensibilite", "secousses", "cinema"]:
			set(k, c.get_value("jeu", k, get(k)))
	applique()

func regle(k: String, v) -> void:
	set(k, v)
	applique()
	var c := ConfigFile.new()
	for q in ["chute", "gore", "invincible", "qualite", "volume", "sensibilite", "secousses", "cinema"]:
		c.set_value("jeu", q, get(q))
	var e := c.save(F)
	if e != OK:
		push_error("Reglages non enregistres : %s" % error_string(e))
	change.emit()

func applique() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][qualite]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if qualite < 2 and not mobile and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.67, 0.85, 1.0][qualite]
	vp.mesh_lod_threshold = [3.0, 1.5, 1.0][qualite]
