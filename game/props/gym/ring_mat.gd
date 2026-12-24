class_name GymRingMat
extends GymRingProp
## A yoga mat to roll out and lie on. Lying down, a class on tape can be picked:
## breathing, in which the lamps breathe too, or stretching.
##
## Heads go toward -Z. The origin is on the floor under the middle.

const LONG := 1.8
const WIDE := 0.62
const THICK := 0.007
const BLANKET := "gym_blanket"
const CLASSES: Array[String] = ["Breathing", "Stretching", "Just lie here"]
## Each step: a line of the tape, how to be, seconds after the line, and whether
## the breath goes in (1) or out (-1).
const BREATHING: Array[Array] = [["breath_1", "lie", 1.5, 0], ["breath_2", "lie", 2.4, 1], ["breath_3", "lie", 3.4, -1], ["breath_4", "lie", 3.8, 1],
		["breath_5", "lie", 4.4, -1], ["breath_6", "lie", 1.5, 0], ["breath_4", "lie", 3.8, 1], ["breath_5", "lie", 4.4, -1], ["breath_7", "lie", 0.8, 0],
		["breath_4", "lie", 4.0, 1], ["breath_5", "lie", 5.0, -1], ["breath_8", "lie", 2.0, 0]]
const STRETCHING: Array[Array] = [["stretch_1", "long", 5.0, 0], ["stretch_2", "sit", 4.0, 0], ["stretch_3", "fold", 7.0, 0], ["stretch_4", "one_side", 6.0, 0],
		["stretch_5", "other_side", 6.0, 0], ["stretch_6", "cat", 6.0, 0], ["stretch_7", "lie", 3.0, 0]]
## Where the eyes are, where they look, and which way is up.
const POSES: Dictionary[String, Array] = {
	"lie": [Vector3(0, 0.17, -0.62), Vector3(0, 1, 0.2), Vector3(0, 0, -1)],
	"long": [Vector3(0, 0.17, -0.7), Vector3(0, 1, -0.22), Vector3(0, 0, -1)],
	"sit": [Vector3(0, 0.82, -0.12), Vector3(0, -0.12, 1), Vector3.UP],
	"fold": [Vector3(0, 0.42, 0.34), Vector3(0, -0.75, 0.6), Vector3.UP],
	"one_side": [Vector3(0.05, 0.84, -0.12), Vector3(0.62, 0.02, -0.75), Vector3.UP],
	"other_side": [Vector3(-0.05, 0.84, -0.12), Vector3(-1, 0.02, -0.1), Vector3.UP],
	"cat": [Vector3(0, 0.52, -0.3), Vector3(0, -1, -0.35), Vector3(0, 0, -1)],
}

@export var color := "#7fb9e0 r0.9"
@export var out := false

var line := -1

var _sheet: Node3D
var _roll: Node3D
var _spiral: Node3D
var _cover: MeshInstance3D
var _voice: Voice
var _station: PropStation
var _handle: Interactable
var _open := 0.0
var _lesson: Array[Array] = []
var _wait := 0.0
var _choosing := false
var _breath := 0.0
var _breath_goal := 0.0
var _pose_now := Transform3D.IDENTITY
var _pose_goal := "lie"


func _ready() -> void:
	remember()
	_sheet = pivot(Vector3(0, 0, -LONG / 2.0))
	rounded(Vector3(WIDE, THICK, LONG), 0.003, Vector3(0, THICK / 2.0 + 0.001, LONG / 2.0), color, _sheet)
	_roll = pivot(Vector3.ZERO)
	_spiral = pivot(Vector3.ZERO, _roll)
	var dark := Blocks.material("#1c2b4a r0.8")
	var barrel := Blocks.cylinder_mesh(Vector3(1.0, WIDE, 1.0), color)
	var parts: Array[Array] = [[barrel, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)]]
	for side: float in [-1.0, 1.0]: # The end shows its turns.
		var path := PackedVector3Array()
		for i: int in 61:
			var angle := TAU * i / 15.0
			path.append(Vector3(0, cos(angle), sin(angle)) * (0.08 + 0.4 * i / 60.0))
		parts.append([Shapes.tube(path, 0.012, dark, 4), Vector3(side * WIDE / 2.0, 0, 0)])
	part(joined(parts), Vector3.ZERO, _spiral)
	_cover = rounded(Vector3(0.78, 0.09, 1.15), 0.04, Vector3(0, 0.075, 0.36), "#f1ece0 r0.95")
	for i: int in 3:
		box(Vector3(0.782, 0.004, 0.05), Vector3(0, 0.044, 0.2 + i * 0.1), "#7fb9e0 r0.95", _cover)
	_cover.visible = false
	_handle = handle("", Vector3(WIDE, 0.2, 0.3), Vector3(0, 0.08, -0.75), func(_by: Player) -> void: unroll(not out))
	_station = station("Lie down on the mat", "[Esc]  Get up", Vector3(WIDE, 0.16, 1.4), Vector3(0, 0.05, 0.14), POSES.lie[0], Vector3(0, 3, 0))
	_station.began.connect(_lie_down)
	_station.finished.connect(_get_up)
	_station.pressed.connect(_pressed)
	_open = 1.0 if out else 0.0
	set_process(false)
	_show()


func capture() -> Variant:
	return out


func restore(state: Variant) -> void:
	out = state
	_open = 1.0 if out else 0.0
	_show()


func unroll(now := true) -> void:
	out = now
	sound(S + "mat", Vector3.ZERO, -6.0, 1.0 if out else 1.15)
	set_process(true)
	_show()


func _process(delta: float) -> void:
	var goal := 1.0 if out else 0.0
	if _open != goal:
		_open = move_toward(_open, goal, delta / 0.8)
		_show()
	if not _station.in_use():
		if _open == goal:
			set_process(false)
		return
	_teach(delta)
	_breath = lerpf(_breath, _breath_goal, 1.0 - exp(-0.75 * delta))
	if not _lesson.is_empty() and _lesson[0][0] == "breath_1":
		GymRingLights.of(self).breathe(0.7 + 0.3 * _breath)
	var calm := sin(Time.get_ticks_msec() * 0.0011) * 0.006 + _breath * 0.018
	var pose := _transform(_pose_goal)
	_pose_now = _pose_now.interpolate_with(pose, 1.0 - exp(-1.9 * delta))
	_station.aim(global_transform * _pose_now.translated(Vector3(0, calm, 0)))


func _teach(delta: float) -> void:
	if line < 0 or _voice.is_speaking():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	line += 1
	if line >= _lesson.size():
		line = -1
		_breath_goal = 0.0
		if _lesson[0][0] == "breath_1":
			GymRingLights.of(self).breathe(1.0)
		_lesson = []
		_offer()
		return
	var step := _lesson[line]
	_voice.speak("gym_ring/" + String(step[0]))
	_pose_goal = step[1]
	_wait = step[2]
	_breath_goal = float(step[3])


func _pressed(event: InputEvent) -> void:
	var pick := Captions.picked(event)
	if not _choosing or pick < 0 or pick >= CLASSES.size():
		return
	_choosing = false
	Captions.hush(self)
	if pick == 2:
		return
	_lesson = BREATHING if pick == 0 else STRETCHING
	line = -1
	_wait = 0.4
	sound(S + "key", Vector3(0, 0.3, -1.2), -14.0)
	line = 0
	_voice.speak("gym_ring/" + String(_lesson[0][0]))
	_pose_goal = _lesson[0][1]
	_wait = _lesson[0][2]
	fact("gym_ring_class")


func _offer() -> void:
	_choosing = true
	Captions.offer(self, CLASSES)


func _lie_down() -> void:
	if _voice == null:
		_voice = Voice.add_to(self, Vector3(0, 0.6, -1.4), -2.0)
	_cover.visible = Hands.has(self, BLANKET)
	_pose_goal = "lie"
	_pose_now = _transform("lie")
	_station.aim(global_transform * _pose_now)
	_offer()
	set_process(true)


func _get_up() -> void:
	_choosing = false
	line = -1
	_lesson = []
	_breath = 0.0
	_breath_goal = 0.0
	_cover.visible = false
	_voice.quiet()
	var lights: GymRingLights = GymRingLights.of(self)
	if lights != null:
		lights.breathe(1.0)


func _transform(pose: String) -> Transform3D:
	var how := POSES[pose]
	return Transform3D(Basis.looking_at(how[1], how[2]), how[0])


func _show() -> void:
	_sheet.scale.z = maxf(_open, 0.01)
	_sheet.visible = _open > 0.02
	var thick := lerpf(0.068, 0.012, _open)
	_roll.visible = _open < 0.98
	_roll.position = Vector3(0, thick, lerpf(-LONG / 2.0 + 0.08, LONG / 2.0, _open))
	_spiral.scale = Vector3(1, thick * 2.0, thick * 2.0)
	_spiral.rotation.x = _open * 26.0
	_handle.prompt = "Roll up the mat" if out else "Roll out the mat"
	_station.enabled = out
