extends Prop
## An answering machine from before there were any: it takes messages on wire.

const FILE := "penthouse_library/message_"
const MESSAGES := 5

var _reels: Array[Node3D] = []
var _voice: Voice
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _flag: Label3D
var _lamp: MeshInstance3D
var _playing := 0
var _run := 0
var _heard := false


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.1, 0.196, -0.03))
		lathe([Vector2(0.012, 0.0), Vector2(0.078, 0.0), Vector2(0.08, 0.003), Vector2(0.012, 0.004)], Vector3.ZERO, "pent_brass", reel)
		lathe([Vector2(0.046, 0.004), Vector2(0.044, 0.018), Vector2(0.0, 0.018)], Vector3.ZERO, "#8c5a34 r0.35 m0.7", reel)
		for i: int in 3:
			var arm := box(Vector3(0.062, 0.003, 0.012), Vector3(0.04, 0.02, 0).rotated(Vector3.UP, i * TAU / 3), "pent_brass", reel)
			arm.rotation.y = i * TAU / 3
		_reels.append(reel)
	_flag = words(str(MESSAGES), 0.03, Vector3(0.155, 0.06, 0.1325), Color("2a2622"), "typed")
	_lamp = ball(0.008, Vector3(0.155, 0.112, 0.133), "#ff5a30 g2")
	_voice = Voice.add_to(self, Vector3(0, 0.15, 0.15), 1.0)
	_hiss = loop("loop_penthouse_study_hiss", Vector3(0, 0.15, 0.1), -14.0, 8.0)
	_handle = handle("Play the messages", Vector3(0.44, 0.24, 0.32), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		if _playing > 0:
			_stop()
		else:
			_play())
	set_process(false)


func capture() -> Variant:
	return _heard


func restore(state: Variant) -> void:
	_heard = bool(state)
	_lamp.visible = not _heard


func _play() -> void:
	_run += 1
	var mine := _run
	_handle.prompt = "Stop the messages"
	sound("breaker", Vector3(0, 0.1, 0.1), -10.0, 1.3)
	_hiss.play()
	set_process(true)
	for i: int in MESSAGES:
		_playing = i + 1
		_flag.text = str(_playing)
		await get_tree().create_timer(1.1, false).timeout
		if not is_inside_tree() or mine != _run:
			return
		_voice.speak(FILE + str(i + 1))
		while _voice.is_speaking():
			await get_tree().process_frame
			if not is_inside_tree() or mine != _run:
				return
		sound("click", Vector3(0, 0.1, 0.1), -12.0, 0.7)
	_heard = true
	_lamp.hide()
	_stop()


func _stop() -> void:
	_run += 1
	_playing = 0
	_voice.quiet()
	_hiss.stop()
	_flag.text = str(MESSAGES)
	_handle.prompt = "Play the messages"
	sound("breaker", Vector3(0, 0.1, 0.1), -12.0, 1.1)
	set_process(false)


func _process(delta: float) -> void:
	for i: int in 2:
		_reels[i].rotate_y(-delta * (1.7 + i * 0.5))
