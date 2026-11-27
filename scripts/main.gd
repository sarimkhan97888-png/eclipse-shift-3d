extends Node3D

var pivot: Node3D
var pulse_time: float = 0.0
var logo_rect: TextureRect

func _ready() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.04, 0.08)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.35, 0.65)
	environment.ambient_light_energy = 1.4
	environment.glow_enabled = true
	environment.glow_intensity = 1.2
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 2.0
	add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(0, 6, 18)
	cam.look_at(Vector3.ZERO)
	add_child(cam)

	pivot = Node3D.new()
	add_child(pivot)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.55, 0.95)
	mat.metallic = 0.85
	mat.roughness = 0.22
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.4, 0.9)
	mat.emission_energy_multiplier = 0.8
	if ResourceLoader.exists("res://assets/textures/obsidian_albedo.png"):
		mat.albedo_texture = load("res://assets/textures/obsidian_albedo.png")

	for i in range(6):
		var mesh_inst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.0 + i * 0.9
		torus.outer_radius = 2.25 + i * 0.9
		mesh_inst.mesh = torus
		mesh_inst.material_override = mat
		mesh_inst.rotation_degrees = Vector3(i * 25.0, i * 40.0, 0)
		pivot.add_child(mesh_inst)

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
		pivot.rotate_x(sin(pulse_time) * delta * 0.4)
	if logo_rect:
		logo_rect.modulate.a = 0.75 + 0.25 * sin(pulse_time * 3.0)
