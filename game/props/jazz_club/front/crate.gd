class_name LullFrontCrate
extends Prop
## A wooden crate marked THREAD. It clinks. Under the tray of spools is why.
## The origin is on the floor at its middle, and the front is +Z.

const SIZE := Vector3(0.6, 0.38, 0.4)

@export var stencil := "THREAD"
@export var contents := "Rye whiskey, packed under spools of thread."

var stage := 0 # Shut, lid off, tray out.

var _lid: Node3D
var _tray: Node3D
var _bottles: Node3D
var _body: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	var plank := "#b08a58 r0.9"
	for side: float in [-1.0, 1.0]:
		for row: int in 3:
			var y := SIZE.y * (row + 0.5) / 3.0
			box(Vector3(SIZE.x, SIZE.y / 3.0 - 0.006, 0.016), Vector3(0, y, side * (SIZE.z / 2.0 - 0.008)), plank, _body)
			box(Vector3(0.016, SIZE.y / 3.0 - 0.006, SIZE.z - 0.034), Vector3(side * (SIZE.x / 2.0 - 0.008), y, 0), plank, _body)
		for end: float in [-1.0, 1.0]:
			box(Vector3(0.05, SIZE.y, 0.014), Vector3(end * (SIZE.x / 2.0 - 0.025), SIZE.y / 2.0, side * (SIZE.z / 2.0 + 0.007)), "#9a7548 r0.9", _body)
	box(Vector3(SIZE.x - 0.02, 0.014, SIZE.z - 0.02), Vector3(0, 0.007, 0), plank, _body)
	LullFront.merge(_body)
	var sign_of := LullFront.lettering([[stencil, 0.075, Vector3(0, SIZE.y * 0.62, 0)], ["A. LULL & CO.", 0.032, Vector3(0, SIZE.y * 0.36, 0)], ["THIS SIDE UP", 0.022, Vector3(0, SIZE.y * 0.19, 0)]], "#2a2320 r0.95", "sign")
	part(sign_of, Vector3(0, 0, SIZE.z / 2.0 + 0.0012), _body)
	_lid = pivot(Vector3(0, SIZE.y + 0.009, 0))
	for i: int in 4:
		box(Vector3(SIZE.x, 0.016, SIZE.z / 4.0 - 0.006), Vector3(0, 0, SIZE.z * (i - 1.5) / 4.0), plank, _lid)
	for end: float in [-1.0, 1.0]:
		box(Vector3(0.05, 0.014, SIZE.z - 0.02), Vector3(end * SIZE.x * 0.36, -0.014, 0), "#9a7548 r0.9", _lid)
	LullFront.merge(_lid)
	_tray = pivot(Vector3(0, SIZE.y - 0.1, 0))
	box(Vector3(SIZE.x - 0.05, 0.008, SIZE.z - 0.05), Vector3.ZERO, "#cbb48a r0.95", _tray)
	var tints: Array[String] = ["#d9694f r0.8", "#22305c r0.8", "#e6dabd r0.8", "#6f8a6a r0.8", "#c7a052 r0.8"]
	for i: int in 28:
		var at := Vector3(-0.234 + (i % 7) * 0.078, 0, -0.12 + floori(i / 7.0) * 0.08)
		cylinder(0.024, 0.05, at + Vector3(0, 0.03, 0), tints[(i * 3 + floori(i / 7.0)) % 5], _tray)
		cylinder(0.027, 0.006, at + Vector3(0, 0.058, 0), "#d2b484 r0.8", _tray)
	LullFront.merge(_tray)
	_bottles = pivot(Vector3.ZERO)
	for i: int in 12:
		var at := Vector3(-0.225 + (i % 4) * 0.15, 0.02, -0.11 + floori(i / 4.0) * 0.11)
		lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.037, 0.14), Vector2(0.032, 0.165), Vector2(0.014, 0.195), Vector2(0.013, 0.235), Vector2(0, 0.236)], at, ["#2f4a32 r0.1", "#5a3a1c r0.1"][i % 2], _bottles)
		cylinder(0.0155, 0.024, at + Vector3(0, 0.232, 0), "#a8483a r0.4", _bottles)
	LullFront.merge(_bottles)
	_handle = handle("", SIZE + Vector3(0.03, 0.06, 0.05), Vector3(0, SIZE.y / 2.0 + 0.02, 0), func(_player: Player) -> void:
		_show((stage + 1) % 4, false))
	_show(0, true)


## Nudged, opened, emptied of its spools, and shut again.
func _show(now: int, instant: bool) -> void:
	stage = now
	_handle.prompt = ["Nudge the crate", "Lift the lid", "Lift out the spools", "Close the crate"][now]
	_tray.visible = now == 2
	_bottles.visible = now >= 2
	var lid_to := Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(0, SIZE.y * 0.52 + 0.02, SIZE.z / 2.0 + 0.045)) if now >= 2 else Transform3D(Basis.IDENTITY, Vector3(0, SIZE.y + 0.009, 0))
	if instant:
		_lid.transform = lid_to
		return
	match now:
		1:
			sound("jazz_front_clink", Vector3(0, 0.3, 0), -4.0)
			Captions.say(self, "It clinks.")
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			for turn: float in [0.05, -0.04, 0.0]:
				tween.tween_property(self, "rotation:y", rotation.y + turn, 0.09)
		3:
			sound("jazz_front_clink", Vector3(0, 0.3, 0), -7.0, 1.1)
			Captions.say(self, contents)
		_:
			sound("jazz_front_fold", Vector3(0, 0.4, 0), -5.0, 0.6)
	var from := _lid.transform
	if not from.is_equal_approx(lid_to):
		create_tween().tween_method(func(t: float) -> void: _lid.transform = from.interpolate_with(lid_to, t), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> int:
	return stage


func restore(state: Variant) -> void:
	_show(clampi(int(state), 0, 3), true)
