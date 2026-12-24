class_name LullOfficePeriscope
extends Prop
## Gus's way of counting the house without going downstairs: a periscope with four ends.

## Where each end is and looks, on the plan: name, [x, height, z], yaw and pitch in degrees.
const ENDS: Array[Array] = [
	["STAGE", Vector3(-4.6, 4.3, 7.0), -118.0, -16.0], ["HOUSE", Vector3(2.4, 4.5, 6.2), 118.0, -26.0],
	["BAR", Vector3(-12.2, 4.2, 6.2), 128.0, -22.0], ["ALLEY", Vector3(8.6, 4.3, -11.0), -112.0, -18.0],
]
const EYE := Vector3(0, 1.5, 0.42)

var end := 0

var _station: PropStation
var _tube: Node3D
var _eyepiece: PenthouseEyepiece
var _look := Vector2.ZERO


func _ready() -> void:
	_tube = pivot(Vector3(0, 1.5, 0))
	var brass := "#b8924e r0.32 m0.9"
	lathe([Vector2(0, -0.17), Vector2(0.06, -0.16), Vector2(0.07, -0.14), Vector2(0.07, 0.1), Vector2(0.056, 0.14), Vector2(0.052, 2.1)], Vector3.ZERO, brass, _tube).visibility_range_end = 0.0
	for y: float in [-0.1, 0.06, 0.5, 1.2]:
		lathe([Vector2(0.052, 0), Vector2(0.079, 0.004), Vector2(0.079, 0.016), Vector2(0.052, 0.02)], Vector3(0, y, 0), "#7a5a2c r0.35 m0.9", _tube)
	var eye := lathe([Vector2(0.035, 0), Vector2(0.035, 0.03), Vector2(0.045, 0.045), Vector2(0.04, 0.055), Vector2(0.025, 0.05), Vector2(0, 0.045)], Vector3(0, -0.02, 0.055), "#17130f r0.35", _tube)
	eye.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.06, -0.1, 0), Vector3(side * 0.19, -0.13, 0.01)], 0.009, brass, _tube)
		cylinder(0.016, 0.1, Vector3(side * 0.2, -0.132, 0.01), "#4a2a18 r0.5", _tube).rotation.z = PI / 2.0
	words("COUNT TWICE", 0.014, Vector3(0, 0.12, 0.066), Color("2a1c10"), "sign", _tube).visibility_range_end = 4.0
	_station = station("Count the house", "[Mouse] [WASD]  Look      [Space]  The next room      [Esc]  Step back", Vector3(0.5, 0.5, 0.3), Vector3(0, 1.45, 0.06), EYE, Vector3(0, 1.5, 0))
	_station.field_of_view = 44.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _begin() -> void:
	_eyepiece = PenthouseEyepiece.new()
	add_child(_eyepiece)
	_eyepiece._paint.set_shader_parameter(&"marks", 0.35)
	_look = Vector2.ZERO
	sound("jazz_office_scope", Vector3(0, 1.5, 0), -8.0)
	set_process(true)
	_place()
	fact("jazz_office_periscope")


func _finish() -> void:
	set_process(false)
	if _eyepiece != null:
		_eyepiece.open = false
		_eyepiece = null
	_station.view.transform = Transform3D(Basis.IDENTITY, EYE - _station.position)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(-(event as InputEventMouseMotion).screen_relative * 0.0012)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		next_end()


func next_end() -> void:
	end = (end + 1) % ENDS.size()
	_look = Vector2.ZERO
	sound("jazz_office_scope", Vector3(0, 1.5, 0), -8.0, 1.1)
	if _eyepiece != null:
		_eyepiece._opening = 0.0
	_place()


func _turn(by: Vector2) -> void:
	_look = Vector2(clampf(_look.x + by.x, -0.85, 0.85), clampf(_look.y + by.y, -0.4, 0.35))
	_place()


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_turn(-stick * delta * 0.7)


func _place() -> void:
	var at := (get_parent() as Node3D).to_global(ENDS[end][1] as Vector3)
	_station.aim(Transform3D(Basis.from_euler(Vector3(deg_to_rad(ENDS[end][3]) + _look.y, deg_to_rad(ENDS[end][2]) + _look.x, 0)), at))
	_tube.rotation.y = _look.x * 0.4
	if _eyepiece != null:
		_eyepiece.left.text = ENDS[end][0]
		_eyepiece.right.text = "TICKETS  0\nHEADS  1"
