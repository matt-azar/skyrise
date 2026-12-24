class_name HospitalTheaterPhonograph
extends Prop
## A wax cylinder phonograph. Wind it, put on one of three cylinders and set the needle
## down. "On Sleep" is the lecture, and it waits for whoever works the lantern.

const RECORDS: Array[Dictionary] = [
	{"id": "lecture", "title": "On Sleep", "by": "Dr. J. Hale", "tint": "#17307f r0.5"},
	{"id": "founder", "title": "A Few Words", "by": "Mrs. C. Hale", "tint": "#7a2418 r0.5"},
	{"id": "cradle", "title": "Cradle Song", "by": "the Nurses' Quintet", "tint": "#8a6a2a r0.5"},
]
const FULL := 3 # Turns of the crank, near enough.
const BRASS := "#b58a3e r0.25 m0.9"
const WAX := "#3a2418 r0.35"

var voice: Voice
var which := 0
var wound := 0
var is_playing := false

var _cylinder: Node3D
var _arm: Node3D
var _crank: Node3D
var _groove: AudioStreamPlayer3D
var _song: AudioStreamPlayer3D
var _needle: Interactable
var _winder: Interactable
var _boxes: Array[Interactable] = []
var _band: MeshInstance3D
var _house: HospitalTheater


func _ready() -> void:
	remember()
	_cylinder = pivot(Vector3(0.02, 1.075, 0.03))
	var roll := part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.03, -0.06), Vector2(0.033, -0.056), Vector2(0.033, 0.056), Vector2(0.03, 0.06), Vector2(0.0, 0.06)]), Blocks.material(WAX)), Vector3.ZERO, _cylinder)
	roll.rotation.z = PI / 2.0
	_band = part(Blocks.cylinder_mesh(Vector3(0.068, 0.014, 0.068), RECORDS[0].tint), Vector3(0.058, 0, 0), _cylinder)
	_band.rotation.z = PI / 2.0
	for x: float in [-0.075, 0.085]:
		cylinder(0.008, 0.03, Vector3(0.02 + x, 1.075, 0.03), BRASS).rotation.z = PI / 2.0
	_arm = pivot(Vector3(0.02, 1.125, 0.03)) # The reproducer, which the horn hangs on.
	cylinder(0.022, 0.012, Vector3.ZERO, BRASS, _arm)
	tube([Vector3(0, 0.0, 0), Vector3(0, -0.012, 0.0), Vector3(0, -0.02, 0.002)] as Array[Vector3], 0.002, "#b9bcbc r0.28 m0.85", _arm)
	_crank = pivot(Vector3(0.19, 0.99, 0.02))
	tube([Vector3.ZERO, Vector3(0.03, 0, 0), Vector3(0.035, -0.06, 0), Vector3(0.05, -0.062, 0)] as Array[Vector3], 0.006, BRASS, _crank)
	cylinder(0.011, 0.045, Vector3(0.07, -0.062, 0), "#1c1a19 r0.5", _crank).rotation.z = PI / 2.0
	_groove = loop("loop_hospital_theater_cylinder", Vector3(0, 1.4, 0.3), -16.0, 14.0)
	_song = loop("hospital_theater_cradle", Vector3(0, 1.4, 0.3), -2.0, 18.0)
	_song.finished.connect(stop_playing)
	voice = Voice.add_to(self, Vector3(0, 1.4, 0.3), 3.0)
	voice.earshot = 16.0
	voice.said.connect(func(line: String) -> void:
		if is_playing and which == 1:
			_next_words(line))
	_needle = handle("", Vector3(0.28, 0.16, 0.24), Vector3(0.0, 1.11, 0.04), func(_by: Player) -> void:
		if is_playing:
			stop_playing()
		else:
			start_playing())
	_winder = handle("Wind the phonograph", Vector3(0.14, 0.22, 0.2), Vector3(0.25, 0.97, 0.02), func(_by: Player) -> void: wind())
	for i: int in RECORDS.size():
		var record := RECORDS[i]
		var at := Vector3(-0.2 + i * 0.1, 0.62, 0.1)
		cylinder(0.041, 0.13, at, record.tint)
		cylinder(0.043, 0.02, at + Vector3(0, 0.06, 0), "#d8ccac r0.8")
		var name_card := words(String(record.title).to_upper(), 0.011, at + Vector3(0, 0.0, 0.043), Color("e6dcc0"), "serif_bold")
		name_card.width = 420
		name_card.autowrap_mode = TextServer.AUTOWRAP_WORD
		_boxes.append(handle("", Vector3(0.09, 0.15, 0.1), at, func(_by: Player) -> void: put_on(i)))
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_house = HospitalTheater.of(self)
		if _house != null:
			_house.phonograph = self
			_house.lecture_changed.connect(_show))
	_show()


func wind() -> void:
	if wound >= FULL:
		Captions.say(self, "Fully wound. It would rather not be asked again.")
		return
	wound += 1
	sound("hospital_theater_wind", Vector3(0.2, 1.0, 0), -8.0, 0.92 + 0.05 * wound)
	create_tween().tween_property(_crank, ^"rotation:x", _crank.rotation.x + TAU * 2.0, 1.0).set_trans(Tween.TRANS_SINE)
	_show()


func put_on(record: int) -> void:
	if is_playing:
		stop_playing()
	which = record
	sound("hospital_theater_needle", Vector3(0, 1.0, 0), -14.0, 1.4)
	_show()


func start_playing() -> void:
	if wound == 0:
		Captions.say(self, "The spring is slack. It wants winding.")
		return
	is_playing = true
	sound("hospital_theater_needle", Vector3(0, 1.1, 0), -8.0)
	set_process(true)
	match which:
		0:
			_groove.play()
			if _house != null:
				_house.begin()
		1:
			_groove.play()
			voice.speak(HospitalTheater.VOICES + "founder_1")
		2:
			_song.play()
	_show()


func stop_playing() -> void:
	if not is_playing:
		return
	is_playing = false
	wound = 0
	sound("hospital_theater_needle", Vector3(0, 1.1, 0), -12.0, 1.2)
	_groove.stop()
	_song.stop()
	set_process(false)
	if which == 0 and _house != null:
		_house.stop_lecture()
	voice.quiet()
	_show()


func _next_words(line: String) -> void:
	var number := line.get_slice("_", line.count("_")).to_int() + 1
	await get_tree().create_timer(0.8, false).timeout
	if not is_playing or which != 1:
		return
	if Voice.text_of(HospitalTheater.VOICES + "founder_%d" % number).is_empty():
		stop_playing()
	else:
		voice.speak(HospitalTheater.VOICES + "founder_%d" % number)


func _process(delta: float) -> void:
	_cylinder.rotation.x += delta * TAU * 2.5
	_arm.position.x = 0.02 + sin(Time.get_ticks_msec() / 20000.0) * 0.035
	_crank.rotation.x -= delta * 0.12
	if which == 0 and _house != null and (_house.step == "" or (_house.step == "asleep" and not voice.is_speaking() and _house.has_ended)):
		stop_playing()


func _show() -> void:
	_needle.prompt = "Lift the needle" if is_playing else "Play \"%s\"" % RECORDS[which].title
	_winder.collision_layer = 0 if is_playing else Interactable.LAYER
	(_band.mesh as CylinderMesh).material = Blocks.material(RECORDS[which].tint)
	_arm.rotation.x = 0.0 if is_playing else -0.5
	for i: int in _boxes.size():
		_boxes[i].prompt = "%s, by %s%s" % [RECORDS[i].title, RECORDS[i].by, " (on the machine)" if i == which else ""]


func capture() -> Variant:
	return {"which": which, "wound": wound}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	which = clampi(int(saved.get("which", 0)), 0, RECORDS.size() - 1)
	wound = clampi(int(saved.get("wound", 0)), 0, FULL)
	_show()
