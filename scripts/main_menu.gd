extends Control

@onready var level_box: HBoxContainer = $Center/Panel/VBox/LevelRow
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var lbl_best: Label = $Center/Panel/VBox/LblBest
@onready var chk_sfx: CheckBox = $SettingsPanel/VBox/ChkSfx
@onready var slider_sens: HSlider = $SettingsPanel/VBox/SliderSens
@onready var chk_hq: CheckBox = $SettingsPanel/VBox/ChkHq

func _ready() -> void:
	get_tree().paused = false
	settings_panel.visible = false
	_build_level_buttons()
	_refresh_best_label()

	$Center/Panel/VBox/BtnPlay.pressed.connect(func(): SoundFX.click(); GameState.start_level(SaveSystem.unlocked_level))
	$Center/Panel/VBox/BtnSettings.pressed.connect(func(): SoundFX.click(); _open_settings())
	$SettingsPanel/VBox/BtnClose.pressed.connect(func(): SoundFX.click(); _close_settings())

	chk_sfx.toggled.connect(func(v): SaveSystem.sfx_enabled = v; SaveSystem.save_data(); if v: SoundFX.click())
	slider_sens.value_changed.connect(func(v): SaveSystem.sensitivity = v; SaveSystem.save_data())
	chk_hq.toggled.connect(func(v): SaveSystem.high_graphics = v; SaveSystem.save_data())

func _build_level_buttons() -> void:
	for c in level_box.get_children():
		c.queue_free()
	for lvl in range(1, 6):
		var b := Button.new()
		var unlocked := lvl <= SaveSystem.unlocked_level
		b.text = "L%d" % lvl if unlocked else "L%d [LOCK]" % lvl
		b.disabled = not unlocked
		b.custom_minimum_size = Vector2(106, 54)
		var target_lvl := lvl
		b.pressed.connect(func(): SoundFX.click(); GameState.start_level(target_lvl))
		level_box.add_child(b)

func _refresh_best_label() -> void:
	var total_best := 0
	for lvl in range(1, 6):
		total_best += int(SaveSystem.best_scores.get(lvl, 0))
	lbl_best.text = "Unlocked Stage: %d/5   |   Total Best Score: %d" % [SaveSystem.unlocked_level, total_best]

func _open_settings() -> void:
	chk_sfx.button_pressed = SaveSystem.sfx_enabled
	slider_sens.value = SaveSystem.sensitivity
	chk_hq.button_pressed = SaveSystem.high_graphics
	settings_panel.visible = true

func _close_settings() -> void:
	settings_panel.visible = false
