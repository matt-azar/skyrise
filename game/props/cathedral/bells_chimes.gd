class_name CathedralBellsChimes
extends Prop
## A chiming frame on the wall: eight cords that work small hammers up in the belfry, so one
## person can ring tunes. Keys 1 to 8, or a click on a cord. The origin is on the floor
## against the wall, and it faces +Z. Cord 1 is the treble, on the right.

const STEP := 0.105
const HEIGHT := 1.32

var _cords: Array[Node3D] = []
var _station: PropStation


func _ready() -> void:
	for i: int in 8:
		var cord := pivot(Vector3(_x(i), 0, 0.12))
		cylinder(0.0055, 0.78, Vector3(0, HEIGHT, 0), "#b3a27c r0.95", cord)
		cylinder(0.013, 0.13, Vector3(0, HEIGHT, 0), "cathedral_cobalt_loose", cord)
		_cords.append(cord)
		words(str(i + 1), 0.045, Vector3(_x(i), 0.85, 0.161), Color("d2a550"), "serif_bold").visibility_range_end = 8.0
	_station = station("Chime the bells", "[1] to [8]  Pull a cord", Vector3(0.95, 0.9, 0.14), Vector3(0, HEIGHT, 0.12), Vector3(0, 1.55, 1.0), Vector3(0, 1.32, 0))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)


static func _x(i: int) -> float:
	return (3.5 - i) * STEP


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var camera := get_viewport().get_camera_3d()
		for i: int in 8:
			var at := camera.unproject_position(to_global(Vector3(_x(i), HEIGHT, 0.12)))
			var side := camera.unproject_position(to_global(Vector3(_x(i) + STEP / 2.0, HEIGHT, 0.12)))
			if absf(at.x - click.position.x) < absf(at.x - side.x):
				which = i
	if which >= 0 and which < 8:
		pull(which + 1)


func pull(bell: int) -> void:
	var ring := CathedralBellsRing.of(self)
	if ring == null:
		return
	if ring.up or ring.is_moving() and ring.rows.size() > 0:
		Captions.say(self, "Not while the bells are swinging.", 2.0)
		return
	ring.tap(bell)
	var cord := _cords[bell - 1]
	var tug := create_tween()
	tug.tween_property(cord, ^"position:z", 0.17, 0.05)
	tug.tween_property(cord, ^"position:z", 0.12, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
