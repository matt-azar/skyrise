extends Prop
## Camera 5, which has the whole set in view. It can be panned by hand. During a
## show it turns by itself.

const SPEED := 0.5
const PAN := 0.75
const TILT := 0.35
const EYE := 1.5

var pan := 0.0
var tilt := 0.12

var _turn: Node3D
var _nod: Node3D
var _station: PropStation
var _tally: MeshInstance3D
var _net: TvNet
var _wanted := Vector2(0, 0.12)
var _follows := false


func _ready() -> void:
	QuizSet.join(self, &"quiz_camera")
	remember()
	_turn = pivot(Vector3(0, EYE, 0))
	_nod = pivot(Vector3.ZERO, _turn)
	rounded(Vector3(0.34, 0.36, 0.66), 0.03, Vector3(0, 0, -0.05), "#a79f8d r0.55", _nod)
	rounded(Vector3(0.345, 0.05, 0.665), 0.01, Vector3(0, -0.08, -0.05), "#c9652a r0.6", _nod)
	box(Vector3(0.347, 0.02, 0.662), Vector3(0, -0.13, -0.05), "#c79a3a r0.6", _nod)
	box(Vector3(0.347, 0.02, 0.662), Vector3(0, -0.165, -0.05), "#2f6f73 r0.6", _nod)
	for ring: Vector3 in [Vector3(0.105, 0.14, 0.33), Vector3(0.12, 0.05, 0.42), Vector3(0.09, 0.03, 0.46)]:
		cylinder(ring.x, ring.y, Vector3(0, 0.01, ring.z), "#121316 r0.4", _nod).rotation.x = PI / 2.0
	cylinder(0.075, 0.004, Vector3(0, 0.01, 0.477), "#0f1013 r0.05", _nod).rotation.x = PI / 2.0
	words("5", 0.2, Vector3(0.176, 0.05, 0.0), QuizSet.NAVY, "bold", _nod).rotation.y = PI / 2.0
	words("5", 0.2, Vector3(-0.176, 0.05, 0.0), QuizSet.NAVY, "bold", _nod).rotation.y = -PI / 2.0
	rounded(Vector3(0.3, 0.21, 0.2), 0.015, Vector3(0, 0.28, -0.24), "#121316 r0.8", _nod)
	_tally = rounded(Vector3(0.1, 0.05, 0.04), 0.01, Vector3(0, 0.215, 0.2), "#ff3a24 g3", _nod)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.12, -0.16, -0.25), Vector3(side * 0.24, -0.22, -0.5), Vector3(side * 0.24, -0.2, -0.75)], 0.013, "#121316 r0.6", _nod)
		cylinder(0.02, 0.12, Vector3(side * 0.24, -0.2, -0.76), "#121316 r0.9", _nod).rotation.x = PI / 2.0
	var glass := TvScreen.make(&"cam5", Vector2(0.256, 0.144))
	glass.position = Vector3(0, 0.285, -0.342)
	glass.rotation.y = PI
	_nod.add_child(glass)
	var mount := pivot(Vector3(0, 0.01, 0.5), _nod)
	mount.rotation.y = PI
	_net = TvNet.of(self)
	_net.add_camera(&"cam5", "Camera 5: Top Floor", mount, 62.0)
	_net.on_air_changed.connect(func(_live: bool) -> void: _show_tally())
	_net.program_changed.connect(_show_tally)
	_station = station("Operate camera 5", "[A] [D]  Pan   [W] [S]  Tilt   [Esc]  Step away", Vector3(0.6, 0.6, 0.5), Vector3(0, EYE - 0.1, -0.5), Vector3(0, EYE + 0.33, -0.72), Vector3(0, EYE + 0.27, 0))
	QuizSet.face_back(_station)
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void:
		_follows = false
		set_process(true))
	_station.finished.connect(func() -> void: _wanted = Vector2(pan, tilt))
	Blocks.light_from_probes(self)
	_show_tally()
	_place()
	set_process(false)


func capture() -> Variant:
	return [pan, tilt]


func restore(state: Variant) -> void:
	pan = clampf(float(state[0]), -PAN, PAN)
	tilt = clampf(float(state[1]), -TILT, TILT)
	_wanted = Vector2(pan, tilt)
	_place()


## Nobody is on this camera, but it follows the show.
func quiz_watch(focus: Vector3) -> void:
	if _station.in_use():
		return
	var way := to_local(focus) - _turn.position
	_wanted = Vector2(clampf(atan2(way.x, way.z) * 0.45, -PAN, PAN), clampf(atan2(way.y, Vector2(way.x, way.z).length()) * 0.5 + 0.06, -TILT, TILT))
	_follows = true
	set_process(true)


func quiz_idle() -> void:
	if not _station.in_use():
		_wanted = Vector2(0, 0.12)
		_follows = true
		set_process(true)


func _process(delta: float) -> void:
	if _station.in_use():
		var stick := _station.stick()
		pan = clampf(pan - stick.x * SPEED * delta, -PAN, PAN)
		tilt = clampf(tilt - stick.y * SPEED * 0.6 * delta, -TILT, TILT)
	elif _follows:
		var now := Vector2(pan, tilt).move_toward(_wanted, 0.22 * delta)
		pan = now.x
		tilt = now.y
		_follows = now != _wanted
	else:
		set_process(false)
	_place()
	if _station.in_use():
		_station.aim(_nod.global_transform * Transform3D(Basis.looking_at(Vector3(0, -0.05, 1), Vector3.UP), Vector3(0, 0.33, -0.72)))


func _place() -> void:
	_turn.rotation.y = pan
	_nod.rotation.x = -tilt


func _show_tally() -> void:
	_tally.visible = _net.on_air and _net.program == &"cam5"
