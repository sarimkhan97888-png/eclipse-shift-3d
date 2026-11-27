extends CharacterBody3D

signal hp_changed(current_hp: int, max_hp: int)
signal player_died
signal gravity_flipped(is_inverted: bool)
signal slash_performed(origin_pos: Vector3, dir_vec: Vector3)
signal screen_shake(intensity: float)

@export var move_speed: float = 12.0
@export var dash_speed: float = 30.0
@export var gravity_strength: float = 35.0
@export var max_hp: int = 100

var hp: int = 100
var gravity_dir: float = 1.0
var move_input_x: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var slash_cooldown: float = 0.0
var slash_anim_timer: float = 0.0
var slash_wave_timer: float = 0.0
var slash_dir_x: float = 1.0
var invuln_timer: float = 0.0
var hurt_flash_timer: float = 0.0
var walk_cycle: float = 0.0

@onready var rig: Node3D = $Rig
@onready var torso_mesh: MeshInstance3D = $Rig/Torso
@onready var head: Node3D = $Rig/Head
@onready var left_arm: Node3D = $Rig/LeftArm
@onready var right_arm: Node3D = $Rig/RightArm
@onready var left_leg: Node3D = $Rig/LeftLeg
@onready var right_leg: Node3D = $Rig/RightLeg
@onready var sword_pivot: Node3D = $Rig/RightArm/SwordPivot
@onready var slash_arc: MeshInstance3D = $Rig/SlashArc
@onready var dash_trail: MeshInstance3D = $Rig/DashTrail

var _orig_torso_mat: Material

func _ready() -> void:
	hp = max_hp
	slash_arc.visible = false
	dash_trail.visible = false
	_orig_torso_mat = torso_mesh.material_override
	emit_signal("hp_changed", hp, max_hp)

func set_move_x(val: float) -> void:
	move_input_x = clampf(val, -1.0, 1.0)

func flip_gravity() -> void:
	if get_tree().paused:
		return
	gravity_dir *= -1.0
	velocity.y = gravity_dir * 5.2
	rig.scale.y = -1.0 if gravity_dir < 0.0 else 1.0
	SoundFX.flip_gravity()
	emit_signal("screen_shake", 0.14)
	emit_signal("gravity_flipped", gravity_dir < 0.0)

func trigger_dash() -> void:
	if get_tree().paused or dash_cooldown > 0.0:
		return
	SoundFX.dash()
	dash_timer = 0.19
	dash_cooldown = 0.70
	invuln_timer = 0.25
	dash_trail.visible = true
	emit_signal("screen_shake", 0.16)

func trigger_slash() -> void:
	if get_tree().paused or slash_cooldown > 0.0:
		return
	SoundFX.slash()
	slash_cooldown = 0.28
	slash_anim_timer = 0.16
	slash_wave_timer = 0.19
	slash_dir_x = 1.0 if rig.scale.x >= 0.0 else -1.0
	slash_arc.visible = true
	slash_arc.position = Vector3(1.6, 0.1, 0.0)
	emit_signal("slash_performed", global_position, Vector3(slash_dir_x, 0.0, 0.0))

func take_damage(amount: int, knock_x: float = 0.0) -> void:
	if invuln_timer > 0.0 or hp <= 0:
		return
	hp = maxi(0, hp - amount)
	invuln_timer = 0.65
	hurt_flash_timer = 0.22
	var hurt_mat := StandardMaterial3D.new()
	hurt_mat.albedo_color = Color(1.0, 0.18, 0.18)
	hurt_mat.emission_enabled = true
	hurt_mat.emission = Color(1.0, 0.1, 0.1)
	torso_mesh.material_override = hurt_mat
	if absf(knock_x) > 0.01:
		velocity.x = signf(knock_x) * 11.5
	SoundFX.hurt()
	emit_signal("screen_shake", 0.30)
	emit_signal("hp_changed", hp, max_hp)
	if hp <= 0:
		SoundFX.game_over()
		emit_signal("player_died")

func _physics_process(delta: float) -> void:
	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if slash_cooldown > 0.0:
		slash_cooldown = maxf(0.0, slash_cooldown - delta)
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)

	if hurt_flash_timer > 0.0:
		hurt_flash_timer = maxf(0.0, hurt_flash_timer - delta)
		if hurt_flash_timer <= 0.0:
			torso_mesh.material_override = _orig_torso_mat

	if slash_anim_timer > 0.0:
		slash_anim_timer = maxf(0.0, slash_anim_timer - delta)
		sword_pivot.rotation.x = deg_to_rad(-140.0 * (slash_anim_timer / 0.16))
		if slash_anim_timer <= 0.0:
			sword_pivot.rotation.x = 0.0

	if slash_wave_timer > 0.0:
		slash_wave_timer = maxf(0.0, slash_wave_timer - delta)
		var prog := 1.0 - (slash_wave_timer / 0.19)
		slash_arc.position.x = lerpf(1.4, 4.5, prog)
		slash_arc.scale = Vector3(1.0 + prog * 0.4, 1.0 - prog * 0.25, 1.0)
		if slash_wave_timer <= 0.0:
			slash_arc.visible = false
			slash_arc.scale = Vector3.ONE

	var sens := SaveSystem.sensitivity
	var active_speed := move_speed * (0.9 + 0.15 * sens)

	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
		var d_dir := move_input_x if absf(move_input_x) > 0.1 else slash_dir_x
		velocity.x = signf(d_dir) * dash_speed
		velocity.y = 0.0
		if dash_timer <= 0.0:
			dash_trail.visible = false
	else:
		velocity.x = move_input_x * active_speed
		velocity.y += gravity_dir * gravity_strength * delta

	if absf(velocity.x) > 0.4:
		rig.scale.x = 1.0 if velocity.x > 0.0 else -1.0

	move_and_slide()

	position.x = clampf(position.x, -16.5, 16.5)
	if absf(position.y) > 14.0:
		take_damage(25, -position.x)
		position.y = 0.0
		velocity = Vector3.ZERO

	_animate_limbs(delta)

func _animate_limbs(delta: float) -> void:
	var speed_ratio := clampf(absf(velocity.x) / move_speed, 0.0, 1.5)
	if speed_ratio > 0.08:
		walk_cycle += delta * (9.2 + speed_ratio * 6.5)
	else:
		walk_cycle += delta * 2.4

	var swing := sin(walk_cycle) * 0.82 * speed_ratio
	left_leg.rotation.x = swing
	right_leg.rotation.x = -swing
	left_arm.rotation.x = -swing * 0.9
	right_arm.rotation.x = swing * 0.7 - (0.55 if dash_timer > 0.0 else 0.0)
	head.rotation.z = -velocity.x * 0.015
