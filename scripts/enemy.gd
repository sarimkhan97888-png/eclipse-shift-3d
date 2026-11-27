extends CharacterBody3D

signal enemy_defeated(points: int, world_pos: Vector3)

var speed: float = 4.5
var hp: int = 2
var points_value: int = 100
var target: Node3D = null
var hit_flash_timer: float = 0.0
var knockback_vel: Vector3 = Vector3.ZERO

@onready var body_mesh: MeshInstance3D = $BodyMesh

func setup(p_target: Node3D, p_speed: float, p_hp: int, p_points: int, spawn_pos: Vector3) -> void:
	target = p_target
	speed = p_speed
	hp = p_hp
	points_value = p_points
	global_position = spawn_pos

func take_hit(dmg: int = 1, push_dir: float = 1.0) -> void:
	hp -= dmg
	hit_flash_timer = 0.14
	knockback_vel = Vector3(signf(push_dir) * 14.5, 3.6, 0.0)
	body_mesh.scale = Vector3(1.38, 0.72, 1.38)
	if hp <= 0:
		SoundFX.enemy_down()
		emit_signal("enemy_defeated", points_value, global_position)
		queue_free()

func _physics_process(delta: float) -> void:
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(0.0, hit_flash_timer - delta)
		if hit_flash_timer <= 0.0:
			body_mesh.scale = Vector3.ONE

	if knockback_vel.length() > 0.2:
		velocity = knockback_vel
		knockback_vel = knockback_vel.lerp(Vector3.ZERO, clampf(delta * 12.0, 0.0, 1.0))
		move_and_slide()
		return

	if target == null or not is_instance_valid(target):
		return

	var to_player := target.global_position - global_position
	var dir := Vector3(signf(to_player.x), clampf(to_player.y * 0.35, -0.6, 0.6), 0.0).normalized()
	velocity = dir * speed
	move_and_slide()

	if global_position.distance_to(target.global_position) < 1.35:
		if target.has_method("take_damage"):
			var push_x := signf(target.global_position.x - global_position.x)
			if push_x == 0.0:
				push_x = -1.0
			target.take_damage(12 + GameState.selected_level * 2, push_x)
		global_position += Vector3(signf(global_position.x - target.global_position.x) * 1.6, 0.0, 0.0)
