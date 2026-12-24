class_name MobyLibraryHorn
extends Prop
## A brass horn through the ship's side, with a dial. An ear to it hears whales.

const HEARD: Array[Array] = [
	["loop_moby_library_hull", "The ship's own side, and the sea along it"],
	["loop_moby_library_sperm", "Sperm whales. The clicks are for looking. The rhythms are for talking"],
	["loop_moby_library_humpback", "A humpback, singing. He has no lips either"],
	["loop_moby_library_right", "Right whales, calling each other in"],
	["loop_moby_library_far", "Something, a long way down"],
]
const MOUTH := Vector3(0, 1.5, 0.38)
const DIAL := Vector3(0.36, 1.32, 0.06)
const HINT := "[A] [D]  Turn the horn      [Esc]  Step away"
const LOUD := -4.0
const QUIET := -50.0

var heard := 1

var _needle: Node3D
var _station: PropStation
var _voices: Array[AudioStreamPlayer] = []


func _ready() -> void:
	remember()
	var face := Ironwork.join([
		[Blocks.cylinder_mesh(Vector3(0.24, 0.02, 0.24), "#9a7a3e r0.4 m0.85"), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -0.01))],
		[Blocks.cylinder_mesh(Vector3(0.205, 0.003, 0.205), "#e6dabb r0.6"), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.01))],
	])
	part(face, DIAL)
	for i: int in HEARD.size():
		var way := _way(i)
		words(["SHIP", "SPERM", "HUMP", "RIGHT", "—"][i], 0.017, DIAL + Vector3(way.x * 0.072, way.y * 0.072, 0.0125), Color("2a2018"), "serif_bold").visibility_range_end = 4.0
	_needle = pivot(DIAL + Vector3(0, 0, 0.016))
	part(Ironwork.join([[Shapes.prism(PackedVector2Array([Vector2(-0.007, -0.015), Vector2(0.007, -0.015), Vector2(0, 0.052)]), 0.003, Blocks.material("#6e2a22 r0.6")), Vector3.ZERO],
		[Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#9a7a3e r0.4 m0.85"), 10), Vector3.ZERO]]), Vector3.ZERO, _needle)
	_station = station("Listen at the horn", HINT, Vector3(0.5, 0.5, 0.45), MOUTH - Vector3(0, 0, 0.1), Vector3(-0.14, 1.52, 0.92), Vector3(0.12, 1.42, 0.0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			tune(1)
		elif event.is_action_pressed(&"left"):
			tune(-1))
	_point()


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = clampi(int(state), 0, HEARD.size() - 1)
	_point()


func _way(i: int) -> Vector2:
	return Vector2.UP.rotated(deg_to_rad((i - 2) * 52.0)) * Vector2(1, -1)


func _point() -> void:
	var way := _way(heard)
	_needle.rotation.z = way.angle() - PI / 2.0


func tune(by: int) -> void:
	var to := clampi(heard + by, 0, HEARD.size() - 1)
	if to == heard:
		return
	heard = to
	_point()
	sound("moby_library_horn", DIAL, -12.0, 0.9 + heard * 0.05)
	_blend()


func _begin() -> void:
	Sounds.set_up()
	if _voices.is_empty():
		for one: Array in HEARD:
			var voice := AudioStreamPlayer.new() # Straight into the ear, wherever it is.
			voice.stream = Sounds.stream(one[0])
			voice.volume_db = QUIET
			add_child(voice)
			_voices.append(voice)
	for voice: AudioStreamPlayer in _voices:
		voice.play()
	sound("moby_library_horn", MOUTH, -10.0)
	_blend()


func _end() -> void:
	for voice: AudioStreamPlayer in _voices:
		var tween := voice.create_tween() if voice.is_inside_tree() else null
		if tween == null:
			voice.stop()
			continue
		tween.tween_property(voice, "volume_db", QUIET, 0.6)
		tween.tween_callback(voice.stop)


func _blend() -> void:
	if not _station.in_use():
		return
	_station.say_hint("%s.      %s" % [HEARD[heard][1], HINT])
	for i: int in _voices.size():
		# The sea never quite goes away.
		create_tween().tween_property(_voices[i], "volume_db", LOUD if i == heard else (-19.0 if i == 0 else QUIET), 0.9)


func is_playing(i: int) -> bool:
	return not _voices.is_empty() and _voices[i].playing
