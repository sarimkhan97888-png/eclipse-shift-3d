extends Node

const SAVE_PATH := "user://eclipse_save.cfg"

var unlocked_level: int = 1
var best_scores: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
var sfx_enabled: bool = true
var sensitivity: float = 1.0
var high_graphics: bool = true

func _ready() -> void:
	load_data()

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_level = int(cfg.get_value("progress", "unlocked_level", 1))
	sfx_enabled = bool(cfg.get_value("settings", "sfx_enabled", true))
	sensitivity = float(cfg.get_value("settings", "sensitivity", 1.0))
	high_graphics = bool(cfg.get_value("settings", "high_graphics", true))
	for lvl in range(1, 6):
		best_scores[lvl] = int(cfg.get_value("scores", "lvl_%d" % lvl, 0))

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.set_value("settings", "sfx_enabled", sfx_enabled)
	cfg.set_value("settings", "sensitivity", sensitivity)
	cfg.set_value("settings", "high_graphics", high_graphics)
	for lvl in range(1, 6):
		cfg.set_value("scores", "lvl_%d" % lvl, int(best_scores.get(lvl, 0)))
	cfg.save(SAVE_PATH)

func unlock_next(current_level: int) -> void:
	if current_level >= unlocked_level and current_level < 5:
		unlocked_level = current_level + 1
		save_data()

func record_score(level: int, score: int) -> void:
	var prev := int(best_scores.get(level, 0))
	if score > prev:
		best_scores[level] = score
		save_data()
