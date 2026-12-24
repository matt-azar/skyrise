extends CasinoVowsProp
## A television on top of a long walnut stereo. The records and the pictures are separate.

const TUNES: Array[Array] = [["Orbit for Two", "loop_casino_vows_orbit"], ["Room 6300", "loop_casino_vows_room"], ["Slow Neon", "loop_casino_vows_neon"]]
const SHOWS: Array[String] = ["", "A test card. The star is very sure of itself.", "Live from the roof, the caption says. It must be a slow comet.", "Snow. In Nevada.", "The pool, by the look of it. Nobody is in it but the fish."]

var tune := -1
var channel := 0

var _screen: ShaderMaterial
var _music: AudioStreamPlayer3D
var _snow: AudioStreamPlayer3D
var _dial: Node3D
var _record: MeshInstance3D
var _tuner: MeshInstance3D
var _title: Label3D
var _play: Interactable
var _set: Interactable


## The stereo's own place on the control panel, beside the television's.
class Second extends CasinoVowsProp:
	var work_it := Callable()
	var ask := Callable()

	func work() -> void:
		work_it.call()

	func is_working() -> bool:
		return ask.call()


func _ready() -> void:
	remember()
	join_remote(&"tv")
	var second := Second.new()
	second.work_it = func() -> void: play(-1 if tune >= 0 else 0)
	second.ask = func() -> bool: return tune >= 0
	second.collision_layer = 0
	add_child(second)
	second.join_remote(&"music")
	_screen = ShaderMaterial.new()
	_screen.shader = load("res://game/props/casino/vows_screen.gdshader") as Shader
	var bulge := Shapes.sphere(Vector3(0.52, 0.42, 0.05), _screen, 20)
	bulge.surface_set_material(0, Blocks.material(INK))
	part(bulge, Vector3(-0.07, 1.12, 0.158)).scale = Vector3(1.0, 1.0, 0.4)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.385)
	quad.material = _screen
	part(quad, Vector3(-0.07, 1.12, 0.171))
	for side: Array in [[Vector3(0.53, 0.024, 0.02), Vector3(0, 0.2, 0)], [Vector3(0.53, 0.024, 0.02), Vector3(0, -0.2, 0)], [Vector3(0.024, 0.42, 0.02), Vector3(-0.258, 0, 0)], [Vector3(0.024, 0.42, 0.02), Vector3(0.258, 0, 0)]]:
		rounded(side[0], 0.009, Vector3(-0.07, 1.12, 0.172) + (side[1] as Vector3), GOLD)
	_dial = pivot(Vector3(0.3, 1.24, 0.182))
	cylinder(0.038, 0.02, Vector3.ZERO, INK, _dial).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.05, 0.006), Vector3(0, 0.0, 0.012), "#f3ead2 r0.4", _dial)
	cylinder(0.024, 0.02, Vector3(0.3, 1.12, 0.182), INK).rotation.x = PI / 2.0
	_set = handle("", Vector3(0.78, 0.52, 0.12), Vector3(0, 1.12, 0.17), func(_player: Player) -> void: turn_to((channel + 1) % SHOWS.size()))
	# The turntable under a window in the front, and the radio's lit scale.
	box(Vector3(0.72, 0.4, 0.004), Vector3(0, 0.55, 0.237), "#ecdcb6 r0.4")
	_record = cylinder(0.14, 0.006, Vector3(-0.14, 0.55, 0.245), "#14110f r0.25")
	_record.rotation.x = PI / 2.0
	cylinder(0.046, 0.008, Vector3(-0.14, 0.55, 0.246), "#c8452f r0.6").rotation.x = PI / 2.0
	tube([Vector3(0.03, 0.68, 0.25), Vector3(0.02, 0.6, 0.256), Vector3(-0.05, 0.54, 0.256)], 0.005, "chrome")
	_tuner = box(Vector3(0.24, 0.08, 0.004), Vector3(0.21, 0.64, 0.24), "#33251a r0.4")
	_title = words("", 0.022, Vector3(0.21, 0.64, 0.2435), Color("3a1730"), "script")
	for i: int in 3:
		cylinder(0.018, 0.02, Vector3(0.13 + i * 0.08, 0.5, 0.246), GOLD).rotation.x = PI / 2.0
	_play = handle("", Vector3(0.72, 0.42, 0.1), Vector3(0, 0.55, 0.25), func(_player: Player) -> void: play(tune + 1 if tune + 1 < TUNES.size() else -1))
	_music = loop("loop_casino_vows_orbit", Vector3(0, 0.6, 0.3), -5.0, 17.0)
	_music.unit_size = 5.0
	_snow = loop("loop_radio_static", Vector3(0, 1.1, 0.2), -26.0, 6.0)
	_show()


func capture() -> Variant:
	return [tune, channel]


func restore(state: Variant) -> void:
	tune = clampi(int(state[0]), -1, TUNES.size() - 1)
	channel = clampi(int(state[1]), 0, SHOWS.size() - 1)
	_show()


func work() -> void:
	turn_to(2 if channel == 0 else 0)


func is_working() -> bool:
	return channel > 0


func turn_to(which: int) -> void:
	channel = which
	sound("bowling_bar_dial", _dial.position, -8.0)
	_show()
	if channel > 0:
		Captions.say(self, SHOWS[channel], 3.0)


func play(which: int) -> void:
	tune = which
	sound("hotel_needle", Vector3(-0.1, 0.55, 0.25), -12.0)
	_show()
	if tune >= 0:
		Captions.say(self, "“%s.”" % TUNES[tune][0], 2.5)


func _show() -> void:
	_screen.set_shader_parameter(&"channel", channel)
	_dial.rotation.z = -channel * 0.7
	_set.prompt = "Turn on the television" if channel == 0 else "Turn off the television" if channel == SHOWS.size() - 1 else "Change the channel"
	_play.prompt = "Put on a record" if tune < 0 else "Take off the record" if tune == TUNES.size() - 1 else "Next record"
	_title.text = TUNES[tune][0] if tune >= 0 else ""
	_tuner.material_override = Blocks.material("#ffcf8a g1.1" if tune >= 0 else "#33251a r0.4")
	if tune >= 0:
		_music.stream = Sounds.stream(TUNES[tune][1])
		FloorManager.when_complete(_music.play)
	else:
		_music.stop()
	if channel == 3:
		FloorManager.when_complete(_snow.play)
	else:
		_snow.stop()
	set_process(tune >= 0)
	tell_panel()


func _process(delta: float) -> void:
	_record.rotate_object_local(Vector3.UP, delta * 3.5)
