class_name HauntedStudyPeriscope
extends HauntedProp
## A periscope that Adelaide had put through the wall, to see who was coming.
## It looks into the yard, and at the city past the end of the house.

## Where its two ends are, on the plan: [x, height, z], and which way each looks.
const YARD := Vector3(-10.6, 6.7, 1.75)
const STREET := Vector3(-20.9, 4.6, -2.0)
const YARD_YAW := deg_to_rad(-120.0) # South-east.
const STREET_YAW := deg_to_rad(90.0) # West.
const SOMEBODY := Vector3(0.5, 4.0, 4.6)
const FIELD := 34.0

var is_street := false

var _station: PropStation
var _tube: Node3D
var _eyepiece: PenthouseEyepiece
var _look := Vector2.ZERO
var _ghost: HauntedGhost
var _looks := 0


func _ready() -> void:
	_tube = pivot(Vector3(0, 1.5, 0))
	lathe([Vector2(0.07, -0.16), Vector2(0.075, -0.14), Vector2(0.075, 0.1), Vector2(0.06, 0.14), Vector2(0.055, 1.3)], Vector3.ZERO, "haunted_brass", _tube).visibility_range_end = 0.0
	for y: float in [-0.1, 0.06, 0.4, 0.9]:
		lathe([Vector2(0.056, 0), Vector2(0.083, 0.004), Vector2(0.083, 0.016), Vector2(0.056, 0.02)], Vector3(0, y, 0), "haunted_brass", _tube)
	var eye := lathe([Vector2(0.035, 0), Vector2(0.035, 0.03), Vector2(0.045, 0.045), Vector2(0.04, 0.055), Vector2(0.025, 0.05), Vector2(0, 0.045)], Vector3(0, -0.02, 0.06), "#17130f r0.35", _tube)
	eye.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]: # Handles that fold out.
		tube([Vector3(side * 0.07, -0.1, 0), Vector3(side * 0.2, -0.13, 0.01)], 0.009, "haunted_brass", _tube)
		cylinder(0.017, 0.11, Vector3(side * 0.21, -0.132, 0.01), "haunted_wood", _tube).rotation.z = PI / 2.0
	_station = station("Look through the periscope", "[Mouse] [WASD]  Turn it      [Space]  The other end      [Esc]  Step back", Vector3(0.5, 0.5, 0.3), Vector3(0, 1.45, 0.06), Vector3(0, 1.5, 0.4), Vector3(0, 1.5, 0))
	_station.field_of_view = FIELD
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _begin() -> void:
	_eyepiece = PenthouseEyepiece.new()
	add_child(_eyepiece)
	_eyepiece._paint.set_shader_parameter(&"marks", 0.35)
	_look = Vector2.ZERO
	_looks += 1
	set_process(true)
	_place()
	if not is_street:
		_somebody()


func _finish() -> void:
	set_process(false)
	if _eyepiece != null:
		_eyepiece.open = false
		_eyepiece = null
	if _ghost != null:
		_ghost.fade(0.2)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, 0, -1)), Vector3(0, 1.5, 0.4) - _station.position)


## Every second look, someone stands down in the yard for a while.
func _somebody() -> void:
	if _looks % 2 != 0 or not HauntedStudy.may_startle(self):
		return
	if _ghost == null:
		_ghost = HauntedGhost.add_to(get_parent() as Node3D, "stranger", SOMEBODY + Vector3(0, -4.0 + position.y - fposmod(position.y, 4.0), 0), YARD_YAW)
	await get_tree().create_timer(3.0, false).timeout
	if not is_inside_tree() or not _station.in_use() or is_street:
		return
	_ghost.watches = false
	_ghost.look_at_from_position(_ghost.global_position, Vector3(_station.view.global_position.x, _ghost.global_position.y, _station.view.global_position.z), Vector3.UP, true)
	_ghost.appear(3.0, 0.7)
	await get_tree().create_timer(7.0, false).timeout
	if is_inside_tree():
		_ghost.fade(3.0)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(-(event as InputEventMouseMotion).screen_relative * 0.0012)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		is_street = not is_street
		_look = Vector2.ZERO
		sound("click", Vector3(0, 1.5, 0.1), -8.0, 0.7)
		_eyepiece._opening = 0.0
		_place()


func _turn(by: Vector2) -> void:
	_look = Vector2(clampf(_look.x + by.x, -0.95, 0.95), clampf(_look.y + by.y, -0.55, 0.45))
	_place()


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_turn(-stick * delta * 0.7)


func _place() -> void:
	var end := STREET if is_street else YARD
	var ground := position.y - fposmod(position.y, 4.0)
	var at := (get_parent() as Node3D).to_global(Vector3(end.x, ground + end.y - 4.0, end.z))
	var down := -0.12 if is_street else -0.24
	_station.aim(Transform3D(Basis.from_euler(Vector3(down + _look.y, (STREET_YAW if is_street else YARD_YAW) + _look.x, 0)), at))
	_tube.rotation.y = _look.x * 0.4
	_eyepiece.left.text = "AVENUE" if is_street else "YARD"
	_eyepiece.right.text = "%d°" % roundi(rad_to_deg(_look.x))
