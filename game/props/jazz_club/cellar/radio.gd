class_name LullCellarRadio
extends Prop
## The workman's radio: a dance band, a talk about how gin was made, or nothing.
## After the talk it goes back to the band.

enum {OFF, MUSIC, TALK}

const LINES := 9
const DIAL := Vector3(0, 0.225, 0.096)

var mode := MUSIC

var _next := 0
var _music: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _knob: Node3D
var _glow: MeshInstance3D
var _needle: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_glow = part(Shapes.prism(_arch(0.07, 0.05), 0.004, Blocks.material("#ffcf8a g1.1")), DIAL + Vector3(0, -0.02, 0))
	_needle = pivot(DIAL + Vector3(0, -0.018, 0.004))
	box(Vector3(0.0025, 0.05, 0.001), Vector3(0, 0.025, 0), "#8a1f16 r0.5", _needle)
	_knob = pivot(Vector3(0, 0.075, 0.1))
	var weld := BowlingAssembly.new()
	weld.cylinder(0.017, 0.022, Vector3.ZERO, "#2a1a12 r0.35", Vector3(90, 0, 0), 14)
	weld.box(Vector3(0.003, 0.013, 0.002), Vector3(0, 0.008, 0.0115), "#e6dabd r0.6")
	part(weld.build(), Vector3.ZERO, _knob)
	_handle = handle("", Vector3(0.28, 0.36, 0.22), Vector3(0, 0.18, 0.02), func(_by: Player) -> void:
		sound("click", _knob.position, -9.0)
		tune((mode + 1) % 3))
	_music = loop("loop_hotel_dance_band", DIAL, -12.0, 12.0)
	_hiss = loop("loop_hotel_static", DIAL, -26.0, 6.0)
	_voice = Voice.add_to(self, DIAL, -3.0)
	_voice.earshot = 6.5
	_voice.said.connect(func(_id: String) -> void:
		if mode == TALK:
			get_tree().create_timer(1.6, false).timeout.connect(_talk if _next > 0 else _to_music))
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			tune(mode))


func tune(to: int) -> void:
	mode = to
	_handle.prompt = ["Turn on the radio", "Turn the knob", "Turn off the radio"][mode]
	_glow.visible = mode != OFF
	_needle.rotation.z = [0.9, 0.35, -0.5][mode]
	_knob.rotation.z = [0.8, -0.3, -1.3][mode]
	if not is_inside_tree():
		return
	_voice.quiet()
	_music.stop()
	_hiss.stop()
	if mode == MUSIC:
		_music.play()
	elif mode == TALK:
		_hiss.play()
		_talk()


func _to_music() -> void:
	if mode == TALK:
		tune(MUSIC)


## The next line, if somebody is near enough to hear it.
func _talk() -> void:
	if mode != TALK or not is_inside_tree() or _voice.is_speaking():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > 9.0:
		get_tree().create_timer(2.0, false).timeout.connect(_talk)
		return
	_voice.speak("jazz_cellar/talk_%d" % (_next + 1))
	_next = (_next + 1) % LINES


static func _arch(half: float, high: float) -> PackedVector2Array:
	var made := PackedVector2Array([Vector2(-half, 0), Vector2(half, 0)])
	for i: int in range(1, 12):
		var a := PI * i / 12.0
		made.append(Vector2(cos(a) * half, sin(a) * high + 0.006))
	return made


func capture() -> Variant:
	return [mode, _next]


func restore(state: Variant) -> void:
	_next = int((state as Array)[1])
	tune(int((state as Array)[0]))
