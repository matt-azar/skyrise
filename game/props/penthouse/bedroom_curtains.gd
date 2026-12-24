extends PenthouseRoom
## Curtains along a wall of windows, on one cord. The origin is on the floor at
## the middle of the wall, and the room is on the +Z side.

@export var windows := 3
@export var window_step := 3.0
@export var height := 3.3
@export var material := "pent_velvet"
@export var drawn := false
@export var cord_at := 0.0 ## Along the wall, from the middle.

const OPEN := 0.24 # How much of its width a gathered curtain keeps.

var _halves: Array[Node3D] = []
var _cord: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var wide := window_step / 2.0 + 0.02
	var mesh := pleated(wide, height - 0.05, 10, 0.045, cloth(material))
	var length := windows * window_step + 0.1
	var rail := cylinder(0.016, length, Vector3(0, height, 0), "pent_brass")
	rail.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		ball(0.035, Vector3(side * length / 2.0, height, 0), "pent_brass")
	for i: int in windows:
		var middle := (i - (windows - 1) / 2.0) * window_step
		for side: float in [-1.0, 1.0]:
			var half := pivot(Vector3(middle + side * window_step / 2.0, height - 0.01, 0))
			half.rotation.y = 0.0 if side < 0.0 else PI
			part(mesh, Vector3.ZERO, half)
			_halves.append(half)
	_cord = pivot(Vector3(cord_at, height, 0.09))
	cylinder(0.004, height - 1.15, Vector3(0, -(height - 1.15) / 2.0, 0), "pent_brass", _cord)
	lathe([Vector2(0.0, -0.15), Vector2(0.026, -0.15), Vector2(0.02, -0.055), Vector2(0.026, -0.05), Vector2(0.006, 0.0)], Vector3(0, 1.15 - height + 0.02, 0), "pent_rust", _cord)
	_handle = handle("", Vector3(0.16, 0.75, 0.12), Vector3(cord_at, 1.25, 0.1), func(_player: Player) -> void: _draw_to(not drawn))
	_draw_to(drawn, true)


func more() -> Variant:
	return drawn


func restore_more(state: Variant) -> void:
	_draw_to(bool(state), true)


func _draw_to(now: bool, instant := false) -> void:
	drawn = now
	_handle.prompt = "Open the curtains" if now else "Close the curtains"
	if _tween != null:
		_tween.kill()
	if instant:
		for half: Node3D in _halves:
			half.scale.x = 1.0 if now else OPEN
		return
	sound(S + "curtain", Vector3(cord_at, height, 0), -6.0)
	var tug := create_tween()
	tug.tween_property(_cord, "position:y", height - 0.12, 0.25)
	tug.tween_property(_cord, "position:y", height, 0.5).set_trans(Tween.TRANS_SINE)
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in _halves.size():
		_tween.tween_property(_halves[i], "scale:x", 1.0 if now else OPEN, 1.3).set_delay(0.05 * i)
