extends Control

@onready var logo_box: VBoxContainer = $Center/LogoBox

var elapsed: float = 0.0
var chime_played: bool = false

func _ready() -> void:
	logo_box.modulate.a = 0.0
	logo_box.scale = Vector2(0.75, 0.75)

func _process(delta: float) -> void:
	elapsed += delta
	logo_box.pivot_offset = logo_box.size * 0.5

	if elapsed <= 0.65:
		var t := elapsed / 0.65
		logo_box.modulate.a = t
		var sc := lerpf(0.75, 1.06, t)
		logo_box.scale = Vector2(sc, sc)
		if not chime_played and t > 0.22:
			chime_played = true
			SoundFX.stage_clear()
	elif elapsed <= 1.2:
		var t2 := (elapsed - 0.65) / 0.55
		var sc2 := lerpf(1.06, 1.0, t2)
		logo_box.scale = Vector2(sc2, sc2)
	elif elapsed <= 1.7:
		var t3 := (elapsed - 1.2) / 0.5
		logo_box.modulate.a = 1.0 - t3
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")
