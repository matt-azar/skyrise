class_name CathedralSchoolInstruments
extends Prop
## A case of old instruments to be played: a serpent, a viol and a hurdy-gurdy. The
## number keys are eight notes of a scale, held as long as the key is.

const HINTS := "[1] to [8]  Hold a note      [Esc]  Hang it back"
const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
## [name, where it hangs, its lowest note, recordings]
const KINDS: Array[Array] = [
	["serpent", Vector3(-0.76, 1.42, 0.13), 43, {43: "loop_cathedral_school_serpent_43", 50: "loop_cathedral_school_serpent_50"}],
	["viol", Vector3(0.0, 1.36, 0.12), 50, {50: "loop_cathedral_school_viol_50", 57: "loop_cathedral_school_viol_57", 64: "loop_cathedral_school_viol_64"}],
	["hurdy-gurdy", Vector3(0.76, 1.37, 0.13), 62, {62: "loop_cathedral_school_hurdy_62", 69: "loop_cathedral_school_hurdy_69"}],
]
const OUT := 0.16

var playing := -1

var _things: Array[Node3D] = []
var _stations: Array[PropStation] = []
var _notes: CathedralSchoolNotes
var _held: Dictionary[Key, int] = {}
var _bow: Node3D
var _crank: Node3D
var _drone: AudioStreamPlayer3D
var _time := 0.0


func _ready() -> void:
	_notes = CathedralSchoolNotes.new()
	_notes.position = Vector3(0, 1.4, 0.4)
	add_child(_notes)
	var looks := {
		"serpent": "#231a15 r0.35", "serpent_brass": "#a8843f r0.32 m0.9", "viol": "#7a3f1c r0.3", "viol_dark": "#17110d r0.4", "bow": "#5a2f18 r0.35", "bow_hair": "#d8d0ba r0.8",
		"hurdy": "#96642f r0.4", "hurdy_dark": "#1d1510 r0.45", "hurdy_keys": "#d9cfae r0.4", "hurdy_crank": "#2b2320 r0.4 m0.4"}
	for kind: Array in KINDS:
		_things.append(pivot(kind[1]))
	for id: String in ["serpent", "serpent_brass", "viol", "viol_dark", "hurdy", "hurdy_dark", "hurdy_keys"]:
		var home := 0 if id.begins_with("serpent") else 1 if id.begins_with("viol") else 2
		part(CathedralSchoolKit.carved("instruments", id), Vector3.ZERO, _things[home]).material_override = Blocks.material(looks[id])
	_bow = pivot(Vector3(0.235, 0.0, 0.02), _things[1])
	for id: String in ["bow", "bow_hair"]:
		part(CathedralSchoolKit.carved("instruments", id), Vector3.ZERO, _bow).material_override = Blocks.material(looks[id])
	_crank = pivot(Vector3(0, -0.235, 0.0), _things[2])
	part(CathedralSchoolKit.carved("instruments", "hurdy_crank"), Vector3.ZERO, _crank).material_override = Blocks.material(looks.hurdy_crank)
	for i: int in KINDS.size():
		var at: Vector3 = KINDS[i][1]
		var made := station("Play the " + String(KINDS[i][0]), HINTS, Vector3(0.6, 0.95, 0.2), at + Vector3(0, 0, 0.06), at + Vector3(0, 0.12, 0.98), at + Vector3(0, 0.02, 0.1))
		made.field_of_view = 56.0
		made.began.connect(func() -> void: _begin(i))
		made.finished.connect(func() -> void: _end(i))
		made.pressed.connect(_on_pressed)
		_stations.append(made)
	_drone = loop("loop_cathedral_school_drone", KINDS[2][1], -13.0, 20.0)
	set_process(false)


func _begin(i: int) -> void:
	playing = i
	_time = 0.0
	Captions.say(self, (CathedralSchoolKit.words().instruments as Array)[i], 5.0)
	create_tween().tween_property(_things[i], "position:z", (KINDS[i][1] as Vector3).z + OUT, 0.35).set_trans(Tween.TRANS_SINE)
	if i == 1:
		create_tween().tween_property(_bow, "rotation:z", PI / 2.0 - 0.1, 0.35)
		create_tween().tween_property(_bow, "position", Vector3(0.12, -0.095, 0.115), 0.35)
	set_process(true)


func _end(i: int) -> void:
	for id: int in _held.values():
		_notes.stop(id)
	_held.clear()
	playing = -1
	_drone.stop()
	set_process(false)
	if not is_inside_tree():
		return
	create_tween().tween_property(_things[i], "position:z", (KINDS[i][1] as Vector3).z, 0.35).set_trans(Tween.TRANS_SINE)
	_things[i].rotation = Vector3.ZERO
	if i == 1:
		create_tween().tween_property(_bow, "rotation:z", 0.0, 0.35)
		create_tween().tween_property(_bow, "position", Vector3(0.235, 0.0, 0.02), 0.35)


func sounding() -> int:
	return _held.size()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo or playing < 0:
		return
	var code := key.physical_keycode
	if not key.pressed:
		if _held.has(code):
			_notes.stop(_held[code])
			_held.erase(code)
		return
	var which := Captions.picked(event)
	if which >= 0 and which < SCALE.size() and not _held.has(code):
		_held[code] = _notes.play(KINDS[playing][3], int(KINDS[playing][2]) + SCALE[which], INF, -5.0)


func _process(delta: float) -> void:
	if _held.is_empty():
		_drone.stop()
		return
	_time += delta
	match playing:
		0:
			_things[0].rotation.z = sin(_time * 5.0) * 0.008
		1:
			_bow.position.x = 0.02 + sin(_time * 2.4) * 0.14
		2:
			_crank.rotation.y += delta * 7.0
			if not _drone.playing:
				_drone.play()
