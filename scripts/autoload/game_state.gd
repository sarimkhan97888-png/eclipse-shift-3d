extends Node

var selected_level: int = 1
var current_score: int = 0
var current_combo: int = 1
var is_paused: bool = false

func start_level(lvl: int) -> void:
	selected_level = clampi(lvl, 1, 5)
	current_score = 0
	current_combo = 1
	is_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func go_to_menu() -> void:
	is_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
