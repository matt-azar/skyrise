extends Prop
## A telephone answering machine. The light blinks once for each message.

const MESSAGES: Array[String] = ["message_1", "message_2", "message_3", "message_4", "message_5"]

var heard := 0
var playing := false

var _voice: Voice
var _lamp := StandardMaterial3D.new()
var _reels: Array[Node3D] = []
var _count: Label3D
var _play: Interactable
var _turn := 0


func _ready() -> void:
	remember()
	rounded(Vector3(0.27, 0.055, 0.21), 0.012, Vector3(0, 0.0275, 0), "wood")
	rounded(Vector3(0.255, 0.012, 0.195), 0.004, Vector3(0, 0.06, 0), "#121316 r0.35")
	rounded(Vector3(0.12, 0.006, 0.075), 0.003, Vector3(-0.05, 0.068, -0.045), "#2a2c30 r0.15")
	rounded(Vector3(0.1, 0.003, 0.06), 0.001, Vector3(-0.05, 0.072, -0.045), "#d9cfb8 r0.5")
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(-0.05 + side * 0.024, 0.0745, -0.045))
		cylinder(0.011, 0.002, Vector3.ZERO, "#121316 r0.4", reel)
		for i: int in 3:
			var tooth := box(Vector3(0.005, 0.003, 0.002), Vector3(0, 0.001, 0), "#e2d8c2 r0.4", reel)
			tooth.rotation.y = TAU * i / 3.0
			tooth.translate_object_local(Vector3(0.008, 0, 0))
		_reels.append(reel)
	for i: int in 9: # The speaker.
		box(Vector3(0.07, 0.002, 0.003), Vector3(0.075, 0.067, -0.08 + i * 0.008), "#3a3c40 r0.6")
	for i: int in 4:
		rounded(Vector3(0.035, 0.012, 0.024), 0.004, Vector3(-0.09 + i * 0.045, 0.07, 0.06), ["#c9652a r0.4", "#e2d8c2 r0.4", "#e2d8c2 r0.4", "#2f6f73 r0.4"][i])
	_lamp.albedo_color = Color("#5a1410")
	_lamp.emission = Color("#ff3a24")
	_lamp.emission_energy_multiplier = 3.0
	part(Shapes.sphere(Vector3.ONE * 0.012, _lamp, 10), Vector3(0.1, 0.068, 0.02))
	rounded(Vector3(0.036, 0.004, 0.026), 0.001, Vector3(0.095, 0.067, 0.06), "#1a0808 r0.2")
	_count = words("5", 0.02, Vector3(0.095, 0.0695, 0.06), Color("#ff5a3a"), "terminal")
	_count.rotation.x = -PI / 2.0
	TvWeld.all(self)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0), -2.0)
	_play = handle("Play the messages", Vector3(0.3, 0.12, 0.24), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		if playing:
			_stop()
		else:
			_run())


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = int(state)


func _run() -> void:
	playing = true
	_turn += 1
	var mine := _turn
	_play.prompt = "Stop the messages"
	sound("tv_star_key", Vector3(0, 0.06, 0), -6.0)
	await get_tree().create_timer(0.7, false).timeout
	for i: int in MESSAGES.size():
		if mine != _turn or not is_inside_tree():
			return
		_count.text = str(i + 1)
		_voice.speak("tv_dressing/" + MESSAGES[i])
		if i == MESSAGES.size() - 1:
			sound("page", Vector3(0, 0.06, 0), -12.0, 0.85)
		await _voice.said
		if mine != _turn or not is_inside_tree():
			return
		sound("tv_star_beep", Vector3(0, 0.06, 0), -20.0)
		heard = maxi(heard, i + 1)
		await get_tree().create_timer(1.0, false).timeout
	if mine == _turn and is_inside_tree():
		_stop()


func _stop() -> void:
	_turn += 1
	playing = false
	_voice.quiet()
	_play.prompt = "Play the messages"
	_count.text = str(MESSAGES.size())
	sound("tv_star_key", Vector3(0, 0.06, 0), -8.0, 0.9)


func _process(delta: float) -> void:
	if playing:
		for reel: Node3D in _reels:
			reel.rotation.y -= delta * 2.4
	# Five blinks, then a rest.
	var beat := fmod(Time.get_ticks_msec() / 1000.0, 4.2) / 0.42
	_lamp.emission_enabled = playing or (beat < MESSAGES.size() and fmod(beat, 1.0) < 0.5)
