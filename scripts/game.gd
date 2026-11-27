extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var enemies_container: Node3D = $Enemies
@onready var camera_3d: Camera3D = $Camera3D
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment

@onready var lbl_level: Label = $UI/TopBar/LblLevel
@onready var lbl_score: Label = $UI/TopBar/LblScore
@onready var lbl_progress: Label = $UI/TopBar/LblProgress
@onready var hp_bar: ProgressBar = $UI/TopBar/HpBar

@onready var btn_left: Button = $UI/Controls/LeftRow/BtnLeft
@onready var btn_right: Button = $UI/Controls/LeftRow/BtnRight
@onready var btn_flip: Button = $UI/Controls/RightGrid/BtnFlip
@onready var btn_dash: Button = $UI/Controls/RightGrid/BtnDash
@onready var btn_slash: Button = $UI/Controls/RightGrid/BtnSlash
@onready var btn_pause: Button = $UI/TopBar/BtnPause

@onready var pause_panel: PanelContainer = $UI/PausePanel
@onready var end_panel: PanelContainer = $UI/EndPanel
@onready var lbl_end_title: Label = $UI/EndPanel/VBox/LblEndTitle
@onready var lbl_end_stats: Label = $UI/EndPanel/VBox/LblEndStats
@onready var btn_next_or_retry: Button = $UI/EndPanel/VBox/BtnNextOrRetry

@onready var chk_sfx: CheckBox = $UI/PausePanel/VBox/ChkSfx
@onready var slider_sens: HSlider = $UI/PausePanel/VBox/SliderSens
@onready var chk_hq: CheckBox = $UI/PausePanel/VBox/ChkHq

var level_num: int = 1
var kills_needed: int = 8
var kills_done: int = 0
var spawn_interval: float = 1.6
var spawn_timer: float = 0.6
var enemy_speed: float = 4.2
var enemy_hp: int = 2
var level_finished: bool = false
var left_held: bool = false
var right_held: bool = false
var shake_amount: float = 0.0

var enemy_scene: PackedScene

func _ready() -> void:
	level_num = GameState.selected_level
	kills_needed = 7 + level_num * 4
	spawn_interval = maxf(0.45, 1.75 - level_num * 0.24)
	enemy_speed = 3.9 + level_num * 1.15
	enemy_hp = 1 + int(level_num / 2)

	pause_panel.visible = false
	end_panel.visible = false

	_apply_graphics_setting()
	_sync_settings_ui()
	_build_temple_arena()
	enemy_scene = _create_enemy_scene()

	player.hp_changed.connect(_on_hp_changed)
	player.player_died.connect(_on_player_died)
	player.slash_performed.connect(_on_player_slash)
	player.gravity_flipped.connect(_on_gravity_flipped)
	player.screen_shake.connect(_on_screen_shake)

	btn_left.button_down.connect(func(): left_held = true; _update_move_input())
	btn_left.button_up.connect(func(): left_held = false; _update_move_input())
	btn_right.button_down.connect(func(): right_held = true; _update_move_input())
	btn_right.button_up.connect(func(): right_held = false; _update_move_input())

	btn_flip.pressed.connect(func(): player.flip_gravity())
	btn_dash.pressed.connect(func(): player.trigger_dash())
	btn_slash.pressed.connect(func(): player.trigger_slash())
	btn_pause.pressed.connect(func(): SoundFX.click(); _toggle_pause())

	$UI/PausePanel/VBox/BtnResume.pressed.connect(func(): SoundFX.click(); _toggle_pause())
	$UI/PausePanel/VBox/BtnRestart.pressed.connect(func(): SoundFX.click(); GameState.start_level(level_num))
	$UI/PausePanel/VBox/BtnMenu.pressed.connect(func(): SoundFX.click(); GameState.go_to_menu())

	chk_sfx.toggled.connect(func(v): SaveSystem.sfx_enabled = v; SaveSystem.save_data(); if v: SoundFX.click())
	slider_sens.value_changed.connect(func(v): SaveSystem.sensitivity = v; SaveSystem.save_data())
	chk_hq.toggled.connect(func(v): SaveSystem.high_graphics = v; SaveSystem.save_data(); _apply_graphics_setting())

	btn_next_or_retry.pressed.connect(func(): SoundFX.click(); _on_end_action_pressed())

	_refresh_hud()

func _on_screen_shake(intensity: float) -> void:
	shake_amount = maxf(shake_amount, intensity)

func _apply_graphics_setting() -> void:
	var hq := SaveSystem.high_graphics
	dir_light.shadow_enabled = hq
	if world_env and world_env.environment:
		world_env.environment.fog_enabled = hq

func _sync_settings_ui() -> void:
	chk_sfx.button_pressed = SaveSystem.sfx_enabled
	slider_sens.value = SaveSystem.sensitivity
	chk_hq.button_pressed = SaveSystem.high_graphics

func _update_move_input() -> void:
	var x := 0.0
	if left_held:
		x -= 1.0
	if right_held:
		x += 1.0
	player.set_move_x(x)

func _build_temple_arena() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.position = Vector3(0.0, -5.5, 0.0)
	var floor_mesh := MeshInstance3D.new()
	var f_box := BoxMesh.new()
	f_box.size = Vector3(38.0, 1.2, 10.0)
	floor_mesh.mesh = f_box
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.12, 0.14, 0.24)
	f_mat.roughness = 0.55
	floor_mesh.material_override = f_mat
	var f_col := CollisionShape3D.new()
	var f_shape := BoxShape3D.new()
	f_shape.size = f_box.size
	f_col.shape = f_shape
	floor_body.add_child(floor_mesh)
	floor_body.add_child(f_col)
	add_child(floor_body)

	var ceil_body := StaticBody3D.new()
	ceil_body.position = Vector3(0.0, 6.5, 0.0)
	var ceil_mesh := MeshInstance3D.new()
	var c_box := BoxMesh.new()
	c_box.size = Vector3(38.0, 1.2, 10.0)
	ceil_mesh.mesh = c_box
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color(0.18, 0.11, 0.26)
	c_mat.roughness = 0.6
	ceil_mesh.material_override = c_mat
	var c_col := CollisionShape3D.new()
	var c_shape := BoxShape3D.new()
	c_shape.size = c_box.size
	c_col.shape = c_shape
	ceil_body.add_child(ceil_mesh)
	ceil_body.add_child(c_col)
	add_child(ceil_body)

	for x_pos in [-12.0, -6.0, 0.0, 6.0, 12.0]:
		var pillar := MeshInstance3D.new()
		var p_mesh := CylinderMesh.new()
		p_mesh.top_radius = 0.55
		p_mesh.bottom_radius = 0.65
		p_mesh.height = 11.0
		pillar.mesh = p_mesh
		pillar.position = Vector3(x_pos, 0.5, -4.2)
		var p_mat := StandardMaterial3D.new()
		p_mat.albedo_color = Color(0.17, 0.19, 0.31)
		pillar.material_override = p_mat
		add_child(pillar)

		var lantern := MeshInstance3D.new()
		var l_mesh := SphereMesh.new()
		l_mesh.radius = 0.35
		l_mesh.height = 0.7
		lantern.mesh = l_mesh
		lantern.position = Vector3(x_pos, 2.2 if int(absf(x_pos)) % 12 == 0 else -1.5, -2.5)
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_color = Color(1.0, 0.55, 0.15)
		l_mat.emission_enabled = true
		l_mat.emission = Color(1.0, 0.48, 0.1)
		l_mat.emission_energy_multiplier = 2.2
		lantern.material_override = l_mat
		add_child(lantern)

func _create_enemy_scene() -> PackedScene:
	var scene := PackedScene.new()
	var root := CharacterBody3D.new()
	root.name = "Enemy"
	root.set_script(load("res://scripts/enemy.gd"))

	var mesh := MeshInstance3D.new()
	mesh.name = "BodyMesh"
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 1.5, 1.1)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.2, 0.32)
	mat.emission_enabled = true
	mat.emission = Color(0.65, 0.08, 0.18)
	mat.emission_energy_multiplier = 0.8
	mesh.material_override = mat

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape

	root.add_child(mesh)
	root.add_child(col)
	mesh.owner = root
	col.owner = root

	scene.pack(root)
	return scene

func _process(delta: float) -> void:
	if level_finished or get_tree().paused:
		return

	var shake_offset := Vector3.ZERO
	if shake_amount > 0.0:
		shake_offset = Vector3(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount), 0.0)
		shake_amount = maxf(0.0, shake_amount - delta * 1.8)

	var target_cam_pos := Vector3(player.global_position.x * 0.55, player.global_position.y * 0.25 + 0.8, 15.5) + shake_offset
	camera_3d.global_position = camera_3d.global_position.lerp(target_cam_pos, clampf(delta * 6.5, 0.0, 1.0))
	camera_3d.look_at(Vector3(player.global_position.x * 0.55, player.global_position.y * 0.2, 0.0), Vector3.UP)

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		_spawn_enemy()

func _spawn_enemy() -> void:
	if enemies_container.get_child_count() >= (8 + level_num * 3):
		return
	var side := -1.0 if randf() < 0.5 else 1.0
	var y_band := -3.8 if randf() < 0.55 else 4.8
	var spawn_pos := Vector3(side * 15.5, y_band, 0.0)
	var inst := enemy_scene.instantiate()
	enemies_container.add_child(inst)
	inst.setup(player, enemy_speed * randf_range(0.9, 1.18), enemy_hp, 100 * level_num, spawn_pos)
	inst.enemy_defeated.connect(_on_enemy_defeated)

func _on_player_slash(origin_pos: Vector3, dir_vec: Vector3) -> void:
	var hit_any := false
	for child in enemies_container.get_children():
		if not is_instance_valid(child):
			continue
		var delta_vec: Vector3 = child.global_position - origin_pos
		if absf(delta_vec.y) <= 2.5 and absf(delta_vec.x) <= 4.1:
			if signf(delta_vec.x) == signf(dir_vec.x) or absf(delta_vec.x) < 1.5:
				SoundFX.hit_enemy()
				child.take_hit(1, dir_vec.x)
				hit_any = true
	if hit_any:
		shake_amount = maxf(shake_amount, 0.22)
		GameState.current_combo = mini(12, GameState.current_combo + 1)
	else:
		GameState.current_combo = 1
	_refresh_hud()

func _on_gravity_flipped(_is_inverted: bool) -> void:
	GameState.current_score += 10
	_refresh_hud()

func _on_enemy_defeated(points: int, _pos: Vector3) -> void:
	if level_finished:
		return
	kills_done += 1
	GameState.current_score += points * GameState.current_combo
	SaveSystem.record_score(level_num, GameState.current_score)
	_refresh_hud()

	if kills_done >= kills_needed:
		SoundFX.stage_clear()
		_on_level_cleared()

func _on_hp_changed(cur_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = cur_hp
	_refresh_hud()

func _on_player_died() -> void:
	if level_finished:
		return
	level_finished = true
	SaveSystem.record_score(level_num, GameState.current_score)
	lbl_end_title.text = "FALLEN IN ECLIPSE"
	lbl_end_stats.text = "Stage %d  |  Score: %d  |  Best: %d" % [level_num, GameState.current_score, int(SaveSystem.best_scores.get(level_num, 0))]
	btn_next_or_retry.text = "RETRY STAGE"
	btn_next_or_retry.set_meta("action", "retry")
	end_panel.visible = true

func _on_level_cleared() -> void:
	if level_finished:
		return
	level_finished = true
	SaveSystem.unlock_next(level_num)
	SaveSystem.record_score(level_num, GameState.current_score)
	lbl_end_title.text = "STAGE %d CLEARED!" % level_num
	lbl_end_stats.text = "Score: %d  |  Best: %d" % [GameState.current_score, int(SaveSystem.best_scores.get(level_num, 0))]
	if level_num < 5:
		btn_next_or_retry.text = "NEXT STAGE (%d)" % (level_num + 1)
		btn_next_or_retry.set_meta("action", "next")
	else:
		btn_next_or_retry.text = "ALL STAGES CLEAR (MENU)"
		btn_next_or_retry.set_meta("action", "menu")
	end_panel.visible = true

func _on_end_action_pressed() -> void:
	var act: String = str(btn_next_or_retry.get_meta("action", "retry"))
	if act == "next":
		GameState.start_level(level_num + 1)
	elif act == "menu":
		GameState.go_to_menu()
	else:
		GameState.start_level(level_num)

func _toggle_pause() -> void:
	if level_finished or end_panel.visible:
		return
	var next_paused := not get_tree().paused
	get_tree().paused = next_paused
	GameState.is_paused = next_paused
	pause_panel.visible = next_paused
	if next_paused:
		_sync_settings_ui()

func _refresh_hud() -> void:
	lbl_level.text = "STAGE %d/5  x%d" % [level_num, GameState.current_combo]
	lbl_score.text = "SCORE: %d" % GameState.current_score
	lbl_progress.text = "FOES: %d/%d" % [kills_done, kills_needed]
