class_name HauntedPhonograph
extends HauntedProp
## A phonograph and six wax cylinders of people who talked into it.
## The words are in data/voices/haunted_parlor.json. The player's side is +Z.

const TOP := 0.78
const MANDREL := Vector3(-0.02, TOP + 0.2, 0.04)
const RACK := Vector3(0, 0.44, 0.13)

var playing := -1

var _drum: Node3D
var _wax: MeshInstance3D
var _carriage: Node3D
var _crackle: AudioStreamPlayer3D
var _music: AudioStreamPlayer3D
var _voice: Voice
var _tubes: Array[Node3D] = []
var _stop: Interactable
var _turn := 0
var _along := 0.0


func _ready() -> void:
	var gold := "haunted_brass"
	_drum = pivot(MANDREL)
	_wax = cylinder(0.029, 0.105, Vector3.ZERO, "#3a2416 r0.35", _drum)
	_wax.rotation.z = PI / 2.0
	_wax.visible = false
	cylinder(0.022, 0.125, Vector3.ZERO, gold, _drum).rotation.z = PI / 2.0
	box(Vector3(0.003, 0.052, 0.002), Vector3(0.054, 0, 0), "#d8c8a0", _drum)
	_carriage = pivot(MANDREL + Vector3(-0.045, 0.045, -0.012))
	cylinder(0.02, 0.012, Vector3.ZERO, gold, _carriage)
	tube([Vector3(0, 0.006, 0), Vector3(0, 0.05, -0.02), Vector3(0.03, 0.11, -0.07), Vector3(0.06, 0.14, -0.08)], 0.008, gold, _carriage)
	var horn := pivot(MANDREL + Vector3(0.015, 0.185, -0.092))
	horn.rotation = Vector3(1.12, -0.12, 0)
	var bell: Array[Vector2] = [Vector2(0.008, 0), Vector2(0.018, 0.1), Vector2(0.034, 0.2), Vector2(0.062, 0.3), Vector2(0.11, 0.375), Vector2(0.175, 0.42), Vector2(0.235, 0.435)]
	var inner: Array[Vector2] = []
	for i: int in range(bell.size() - 1, -1, -1):
		inner.append(bell[i] - Vector2(0.003, 0))
	part(HauntedShapes.lathe(PackedVector2Array(bell), Blocks.material("#241318 r0.25 m0.3"), 12), Vector3.ZERO, horn)
	part(HauntedShapes.lathe(PackedVector2Array(inner), Blocks.material("#7a2338 r0.3 m0.4"), 12), Vector3.ZERO, horn)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.232, 0.431), Vector2(0.24, 0.435), Vector2(0.232, 0.439)]), Blocks.material(gold), 12), Vector3.ZERO, horn)
	var listed: Array = HauntedParlorArt.words().cylinders
	for i: int in listed.size():
		var at := RACK + Vector3((i - 2.5) * 0.095, 0, 0)
		var can := pivot(at)
		cylinder(0.034, 0.125, Vector3.ZERO, ["#5a2a24 r0.8", "#2c4a40 r0.8", "#6a4a6a r0.8", "#a88a4a r0.8", "#26263a r0.8", "#8a8272 r0.9"][i], can)
		cylinder(0.0355, 0.02, Vector3(0, 0.058, 0), "#1c1614 r0.6", can)
		box(Vector3(0.04, 0.05, 0.002), Vector3(0, -0.005, 0.0335), "#d9cba6 r0.9", can)
		words(["J.M.", "ADV.", "O.G.", "PIP", "Mme.V", ""][i], 0.014, Vector3(0, -0.004, 0.0352), Color("2a1c18"), "hand", can)
		_tubes.append(can)
		handle("Play the cylinder: " + String(listed[i].label), Vector3(0.088, 0.16, 0.09), at, func(_by: Player) -> void: play(i))
	_stop = handle("Lift the needle", Vector3(0.3, 0.16, 0.24), Vector3(0, TOP + 0.2, 0.04), func(_by: Player) -> void: stop())
	_crackle = loop("loop_haunted_parlor_crackle", MANDREL, -20.0, 12.0)
	_music = AudioStreamPlayer3D.new()
	_music.bus = Sounds.ROOM_BUS
	_music.position = MANDREL
	_music.volume_db = -5.0
	_music.unit_size = 3.0
	add_child(_music)
	_voice = Voice.add_to(self, MANDREL + Vector3(0, 0.3, 0.2), 1.0)
	_show()
	Blocks.light_from_probes(self)


func play(which: int) -> void:
	stop()
	_turn += 1
	var mine := _turn
	playing = which
	_along = 0.0
	_show()
	sound("hotel_crank", Vector3(0.2, TOP + 0.1, 0), -12.0)
	fact("haunted_phonograph")
	await _wait(1.1)
	if mine != _turn:
		return
	sound("hotel_needle", MANDREL, -10.0)
	_crackle.play()
	await _wait(0.9)
	var about: Dictionary = (HauntedParlorArt.words().cylinders as Array)[which]
	if about.has("music") and mine == _turn:
		_music.stream = Sounds.stream(about.music)
		_music.play()
		await _music.finished
	for line: String in about.lines:
		if mine != _turn:
			return
		_voice.speak("haunted_parlor/" + line)
		await _voice.said
		await _wait(0.45)
	await _wait(1.5)
	if mine == _turn:
		stop()


func stop() -> void:
	if playing < 0:
		return
	_turn += 1
	playing = -1
	_crackle.stop()
	if _music.playing:
		_music.stop()
		_music.finished.emit()
	if _voice.is_speaking():
		_voice.quiet()
		_voice.said.emit("")
	_show()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _show() -> void:
	_wax.visible = playing >= 0
	for i: int in _tubes.size():
		_tubes[i].visible = i != playing
	_stop.enabled = playing >= 0
	_stop.collision_layer = Interactable.LAYER if playing >= 0 else 0
	set_process(playing >= 0)


func _process(delta: float) -> void:
	_drum.rotation.x -= delta * 9.0
	_along = minf(_along + delta / 30.0, 1.0)
	_carriage.position.x = MANDREL.x - 0.045 + _along * 0.09
