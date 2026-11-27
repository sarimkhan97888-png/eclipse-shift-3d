extends Node

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(4):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

func play_tone(freq_start: float, freq_end: float, duration: float, volume_db: float = -6.0, wave_type: int = 0) -> void:
	if not SaveSystem.sfx_enabled:
		return
	var sample_rate := 22050
	var samples := maxi(1, int(sample_rate * duration))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false

	var data := PackedByteArray()
	data.resize(samples)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := 1.0 - t
		var freq := lerpf(freq_start, freq_end, t)
		phase += (freq / float(sample_rate)) * TAU
		var s := 0.0
		if wave_type == 0:
			s = sin(phase)
		elif wave_type == 1:
			s = 1.0 if sin(phase) >= 0.0 else -1.0
		else:
			s = (randf() * 2.0 - 1.0) * 0.65 + sin(phase) * 0.35
		data[i] = clampi(int((s * env * 0.78 + 1.0) * 127.5), 0, 255)

	stream.data = data
	var player := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.play()

func click() -> void:
	play_tone(660.0, 960.0, 0.06, -8.0, 0)

func flip_gravity() -> void:
	play_tone(240.0, 820.0, 0.18, -5.0, 0)

func dash() -> void:
	play_tone(540.0, 170.0, 0.14, -5.0, 2)

func slash() -> void:
	play_tone(1040.0, 210.0, 0.13, -4.0, 2)

func hit_enemy() -> void:
	play_tone(340.0, 110.0, 0.11, -4.0, 1)

func enemy_down() -> void:
	play_tone(460.0, 920.0, 0.15, -4.0, 0)

func hurt() -> void:
	play_tone(185.0, 70.0, 0.22, -3.0, 1)

func stage_clear() -> void:
	play_tone(523.25, 1046.5, 0.30, -4.0, 0)

func game_over() -> void:
	play_tone(300.0, 85.0, 0.36, -4.0, 1)
