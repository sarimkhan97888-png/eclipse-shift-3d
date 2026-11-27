extends Node3D

const LANES := [-2.25, 0.0, 2.25]
const PLAYER_Z := 3.0
const ORB_INTERVAL := 1.35

var lane := 1
var target_x := 0.0
var score := 0
var best := 0
var elapsed := 0.0
var spawn_timer := 0.0
var game_over := false
var started := false
var player: Node3D
var arena_ring: MeshInstance3D
var orbit_ring: MeshInstance3D
var orb_nodes: Array[Node3D] = []
var hazard_nodes: Array[Node3D] = []
var score_label: Label
var message_label: Label
var start_button: Button
var hud_logo: Label
var touch_start := Vector2.ZERO
var environment_node: WorldEnvironment
var audio_player: AudioStreamPlayer

func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_player()
	_setup_hud()
	_show_intro()

func _setup_environment() -> void:
	environment_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.012, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.38, 0.68)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.12
	environment_node.environment = env
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_color = Color(0.55, 0.68, 1.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 5.5, 12.5)
	camera.rotation_degrees = Vector3(-19, 0, 0)
	camera.current = true
	camera.fov = 58
	add_child(camera)

func _mat(color: Color, metallic := 0.0, roughness := 0.45, emission := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.8
	return m

func _mesh_node(mesh: Mesh, material: Material, parent: Node, node_name: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = node_name
	n.mesh = mesh
	n.material_override = material
	parent.add_child(n)
	return n

func _setup_world() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(11, 42)
	var floor := _mesh_node(floor_mesh, _mat(Color(0.025, 0.035, 0.085), 0.72, 0.28), self, "EclipseFloor")
	floor.position = Vector3(0, -0.72, -9)

	for x in LANES:
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.035, 0.025, 38)
		var line := _mesh_node(line_mesh, _mat(Color(0.08, 0.55, 0.95), 0.3, 0.25, Color(0.02, 0.18, 0.8)), self, "LaneGuide")
		line.position = Vector3(x, -0.68, -8)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 4.1
	ring_mesh.outer_radius = 4.22
	arena_ring = _mesh_node(ring_mesh, _mat(Color(0.08, 0.38, 0.85), 0.8, 0.2, Color(0.02, 0.16, 0.8)), self, "EclipseRing")
	arena_ring.position = Vector3(0, 0.35, -5.5)
	arena_ring.rotation_degrees = Vector3(78, 0, 0)

	var inner_mesh := TorusMesh.new()
	inner_mesh.inner_radius = 2.85
	inner_mesh.outer_radius = 2.94
	orbit_ring = _mesh_node(inner_mesh, _mat(Color(0.45, 0.18, 0.9), 0.65, 0.2, Color(0.25, 0.04, 0.7)), self, "OrbitRing")
	orbit_ring.position = Vector3(0, 1.8, -5.8)
	orbit_ring.rotation_degrees = Vector3(68, 18, 0)

	# Distant floating monoliths create scale without external assets.
	for i in range(12):
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.28, randf_range(1.2, 3.8), 0.28)
		var pillar := _mesh_node(pillar_mesh, _mat(Color(0.055, 0.075, 0.16), 0.8, 0.25, Color(0.02, 0.05, 0.2)), self, "DistantMonolith")
		var side := -1.0 if i % 2 == 0 else 1.0
		pillar.position = Vector3(side * randf_range(4.4, 6.4), -0.2, -14.0 - float(i) * 2.1)

func _setup_player() -> void:
	player = Node3D.new()
	player.name = "AstralRunner"
	player.position = Vector3(0, 0, PLAYER_Z)
	add_child(player)

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.43
	body_mesh.height = 1.55
	var body := _mesh_node(body_mesh, _mat(Color(0.12, 0.72, 1.0), 0.55, 0.22, Color(0.02, 0.22, 0.9)), player, "CoreBody")
	body.position.y = 0.12

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.34
	head_mesh.height = 0.68
	var head := _mesh_node(head_mesh, _mat(Color(0.55, 0.86, 1.0), 0.35, 0.18, Color(0.12, 0.35, 1.0)), player, "Helmet")
	head.position.y = 1.08

	for side in [-1.0, 1.0]:
		var limb_mesh := CapsuleMesh.new()
		limb_mesh.radius = 0.13
		limb_mesh.height = 0.95
		var arm := _mesh_node(limb_mesh, _mat(Color(0.18, 0.32, 0.62), 0.65, 0.24), player, "Arm")
		arm.position = Vector3(side * 0.53, 0.25, 0)
		arm.rotation.z = side * -0.28
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.16
		leg_mesh.height = 0.78
		var leg := _mesh_node(leg_mesh, _mat(Color(0.09, 0.16, 0.35), 0.6, 0.28), player, "Leg")
		leg.position = Vector3(side * 0.22, -0.62, 0)

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.025, 0.07, 0.72)
	panel.position = Vector2(18, 20)
	panel.size = Vector2(684, 124)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)

	hud_logo = Label.new()
	hud_logo.text = "E C L I P S E   S H I F T"
	hud_logo.position = Vector2(36, 28)
	hud_logo.size = Vector2(640, 44)
	hud_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_logo.add_theme_font_size_override("font_size", 27)
	hud_logo.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	layer.add_child(hud_logo)

	score_label = Label.new()
	score_label.text = "SCORE  0"
	score_label.position = Vector2(36, 77)
	score_label.size = Vector2(640, 38)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 22)
	score_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	layer.add_child(score_label)

	message_label = Label.new()
	message_label.position = Vector2(55, 430)
	message_label.size = Vector2(610, 160)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 25)
	message_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	layer.add_child(message_label)

	start_button = Button.new()
	start_button.text = "ENTER THE ECLIPSE"
	start_button.position = Vector2(155, 620)
	start_button.size = Vector2(410, 72)
	start_button.add_theme_font_size_override("font_size", 21)
	start_button.add_theme_color_override("font_color", Color(0.04, 0.06, 0.13))
	start_button.add_theme_stylebox_override("normal", _button_style(Color(0.35, 0.82, 1.0)))
	start_button.add_theme_stylebox_override("hover", _button_style(Color(0.65, 0.92, 1.0)))
	start_button.pressed.connect(_on_start_pressed)
	layer.add_child(start_button)

	var hint := Label.new()
	hint.text = "SWIPE OR TAP LEFT / RIGHT TO SHIFT LANES"
	hint.position = Vector2(25, 1160)
	hint.size = Vector2(670, 42)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.48, 0.62, 0.82))
	layer.add_child(hint)

func _button_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = 16
	s.corner_radius_top_right = 16
	s.corner_radius_bottom_left = 16
	s.corner_radius_bottom_right = 16
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s

func _show_intro() -> void:
	message_label.text = "A living eclipse is collapsing.\nCollect light. Avoid the void."
	start_button.visible = true

func _on_start_pressed() -> void:
	if game_over:
		_reset_game()
	started = true
	game_over = false
	message_label.text = ""
	start_button.visible = false

func _reset_game() -> void:
	score = 0
	elapsed = 0.0
	spawn_timer = 0.0
	lane = 1
	target_x = 0.0
	for n in orb_nodes + hazard_nodes:
		if is_instance_valid(n):
			n.queue_free()
	orb_nodes.clear()
	hazard_nodes.clear()
	player.position = Vector3(0, 0, PLAYER_Z)
	score_label.text = "SCORE  0"

func _process(delta: float) -> void:
	elapsed += delta
	if arena_ring:
		arena_ring.rotation.z += delta * 0.16
	if orbit_ring:
		orbit_ring.rotation.y += delta * 0.32
		orbit_ring.rotation.z -= delta * 0.12
	if player:
		player.position.x = lerpf(player.position.x, target_x, minf(delta * 9.0, 1.0))
		player.position.y = 0.05 + sin(elapsed * 5.0) * 0.08
		player.rotation.y = lerpf(player.rotation.y, (target_x - player.position.x) * 0.12, delta * 3.0)
		player.rotation.z = sin(elapsed * 4.0) * 0.035
	hud_logo.modulate.a = 0.78 + sin(elapsed * 2.3) * 0.22

	if not started or game_over:
		return

	var speed := 8.0 + minf(float(score) * 0.035, 8.0)
	spawn_timer += delta
	if spawn_timer >= ORB_INTERVAL:
		spawn_timer = 0.0
		_spawn_item()
	_update_items(delta, speed)

func _spawn_item() -> void:
	var chosen_lane := randi_range(0, 2)
	var is_hazard := randf() < 0.34
	var item := Node3D.new()
	item.position = Vector3(LANES[chosen_lane], 0.0, -18.0)
	add_child(item)
	if is_hazard:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.85, 1.3, 0.85)
		_mesh_node(mesh, _mat(Color(0.24, 0.035, 0.16), 0.5, 0.2, Color(0.85, 0.015, 0.12)), item, "VoidShard")
		hazard_nodes.append(item)
	else:
		var mesh := SphereMesh.new()
		mesh.radius = 0.34
		mesh.height = 0.68
		_mesh_node(mesh, _mat(Color(0.3, 0.95, 1.0), 0.2, 0.12, Color(0.05, 0.8, 1.0)), item, "LightOrb")
		orb_nodes.append(item)

func _update_items(delta: float, speed: float) -> void:
	for item in orb_nodes.duplicate():
		if not is_instance_valid(item):
			orb_nodes.erase(item)
			continue
		item.position.z += speed * delta
		item.rotation.y += delta * 2.5
		if item.position.z > PLAYER_Z - 0.5:
			if absf(item.position.x - player.position.x) < 0.95:
				score += 10
				score_label.text = "SCORE  %d" % score
			orb_nodes.erase(item)
			item.queue_free()
		elif item.position.z > 7.0:
			orb_nodes.erase(item)
			item.queue_free()

	for item in hazard_nodes.duplicate():
		if not is_instance_valid(item):
			hazard_nodes.erase(item)
			continue
		item.position.z += speed * delta
		item.rotation.y += delta * 1.1
		if absf(item.position.z - PLAYER_Z) < 0.55 and absf(item.position.x - player.position.x) < 0.9:
			_end_game()
			return
		if item.position.z > 7.0:
			hazard_nodes.erase(item)
			item.queue_free()

func _end_game() -> void:
	game_over = true
	started = false
	best = maxi(best, score)
	message_label.text = "THE VOID FOUND YOU\nScore: %d   Best: %d" % [score, best]
	start_button.text = "SHIFT AGAIN"
	start_button.visible = true

func _shift(direction: int) -> void:
	if not started or game_over:
		return
	lane = clampi(lane + direction, 0, 2)
	target_x = LANES[lane]

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start = event.position
		else:
			var dx := event.position.x - touch_start.x
			if absf(dx) > 35.0:
				_shift(1 if dx > 0 else -1)
			elif event.position.x < get_viewport().get_visible_rect().size.x * 0.5:
				_shift(-1)
			else:
				_shift(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_shift(-1)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_shift(1)
		elif event.keycode == KEY_SPACE and not started:
			_on_start_pressed()
