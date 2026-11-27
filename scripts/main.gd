extends Node3D

var pivot: Node3D
var character: Node3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var pulse_time: float = 0.0
var logo_rect: TextureRect

func _ready() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.04, 0.08)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.28, 0.38, 0.72)
	environment.ambient_light_energy = 1.5
	environment.glow_enabled = true
	environment.glow_intensity = 1.2
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 2.2
	add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(0, 5.5, 16)
	cam.look_at(Vector3(0, 1.5, 0))
	add_child(cam)

	pivot = Node3D.new()
	add_child(pivot)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.18, 0.55, 0.95)
	ring_mat.metallic = 0.85
	ring_mat.roughness = 0.22
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.1, 0.45, 0.95)
	ring_mat.emission_energy_multiplier = 0.85
	if ResourceLoader.exists("res://assets/textures/obsidian_albedo.png"):
		ring_mat.albedo_texture = load("res://assets/textures/obsidian_albedo.png")

	for i in range(6):
		var mesh_inst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.6 + i * 0.95
		torus.outer_radius = 2.82 + i * 0.95
		mesh_inst.mesh = torus
		mesh_inst.material_override = ring_mat
		mesh_inst.rotation_degrees = Vector3(i * 25.0, i * 40.0, 0)
		pivot.add_child(mesh_inst)

	# Animated 3D Character in center
	character = Node3D.new()
	add_child(character)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.9, 0.92, 0.98)
	body_mat.metallic = 0.4
	body_mat.roughness = 0.3

	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.1, 0.85, 1.0)
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(0.1, 0.85, 1.0)
	visor_mat.emission_energy_multiplier = 2.0

	var torso := MeshInstance3D.new()
	var torso_box := BoxMesh.new()
	torso_box.size = Vector3(1.1, 1.4, 0.6)
	torso.mesh = torso_box
	torso.material_override = body_mat
	torso.position = Vector3(0, 1.6, 0)
	character.add_child(torso)

	var head := MeshInstance3D.new()
	var head_sphere := SphereMesh.new()
	head_sphere.radius = 0.48
	head_sphere.height = 0.96
	head.mesh = head_sphere
	head.material_override = body_mat
	head.position = Vector3(0, 2.85, 0)
	character.add_child(head)

	var visor := MeshInstance3D.new()
	var visor_box := BoxMesh.new()
	visor_box.size = Vector3(0.7, 0.22, 0.25)
	visor.mesh = visor_box
	visor.material_override = visor_mat
	visor.position = Vector3(0, 2.88, 0.38)
	character.add_child(visor)

	var limb_mesh := CapsuleMesh.new()
	limb_mesh.radius = 0.2
	limb_mesh.height = 1.1

	left_leg = MeshInstance3D.new()
	left_leg.mesh = limb_mesh
	left_leg.material_override = body_mat
	left_leg.position = Vector3(-0.32, 0.55, 0)
	character.add_child(left_leg)

	right_leg = MeshInstance3D.new()
	right_leg.mesh = limb_mesh
	right_leg.material_override = body_mat
	right_leg.position = Vector3(0.32, 0.55, 0)
	character.add_child(right_leg)

	left_arm = MeshInstance3D.new()
	left_arm.mesh = limb_mesh
	left_arm.material_override = body_mat
	left_arm.position = Vector3(-0.82, 1.65, 0)
	character.add_child(left_arm)

	right_arm = MeshInstance3D.new()
	right_arm.mesh = limb_mesh
	right_arm.material_override = body_mat
	right_arm.position = Vector3(0.82, 1.65, 0)
	character.add_child(right_arm)

	var canvas := CanvasLayer.new()
	add_child(canvas)

	var title := Label.new()
	title.text = "ECLIPSE SHIFT 3D"
	title.add_theme_font_size_override("font_size", 42)
	title.position = Vector2(40, 40)
	canvas.add_child(title)

	if ResourceLoader.exists("res://assets/app_icon.png"):
		logo_rect = TextureRect.new()
		logo_rect.texture = load("res://assets/app_icon.png")
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.custom_minimum_size = Vector2(96, 96)
		logo_rect.position = Vector2(40, 100)
		canvas.add_child(logo_rect)

	if ResourceLoader.exists("res://assets/audio/eclipse_main_theme.wav"):
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/audio/eclipse_main_theme.wav")
		player.autoplay = true
		add_child(player)

func _process(delta: float) -> void:
	pulse_time += delta
	if pivot:
		pivot.rotate_y(delta * 0.9)
		pivot.rotate_x(sin(pulse_time) * delta * 0.35)
	if character:
		character.rotate_y(delta * 0.8)
		character.position.y = abs(sin(pulse_time * 4.0)) * 0.25
		var swing := sin(pulse_time * 6.0) * 0.55
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing
		left_arm.rotation.x = -swing
		right_arm.rotation.x = swing
	if logo_rect:
		logo_rect.modulate.a = 0.75 + 0.25 * sin(pulse_time * 3.0)
