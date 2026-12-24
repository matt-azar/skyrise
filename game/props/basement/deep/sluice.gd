class_name DeepSluice
extends Prop
## An iron gate across the middle cut, in a frame, with a wheel on the towpath and
## a chain on the other side. Raised, it joins the Long Canal to the north one.

const WIDE := 3.6
const LIFT := 2.15
const SECONDS := 5.0

var open := false

var _waters: DeepWaters
var _plate: Node3D
var _wheel: Node3D
var _shape: CollisionShape3D
var _moving := false
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	_waters = DeepWaters.of(self)
	var iron := "#1c1f20 r0.55 m0.6"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.16, 4.4, 0.3), Vector3(side * (WIDE / 2.0 - 0.06), 1.2, 0), iron)
	box(Vector3(WIDE, 0.22, 0.34), Vector3(0, 3.1, 0), iron)
	box(Vector3(WIDE, 0.05, 0.5), Vector3(0, 3.23, 0), iron)
	_plate = pivot(Vector3.ZERO)
	box(Vector3(WIDE - 0.3, 1.75, 0.05), Vector3(0, -0.07, 0), "#3a2c25 r0.75 m0.4", _plate)
	for y: float in [-0.8, -0.2, 0.4, 0.78]:
		box(Vector3(WIDE - 0.3, 0.07, 0.12), Vector3(0, y, 0), "#2c2420 r0.7 m0.4", _plate)
	for x: float in [-1.1, 0.0, 1.1]:
		box(Vector3(0.07, 1.7, 0.1), Vector3(x, -0.07, 0), "#2c2420 r0.7 m0.4", _plate)
		cylinder(0.025, 2.4, Vector3(x * 0.4, 2.0, 0), "#54493c r0.4 m0.8", _plate)
	words("SLUICE No. 2", 0.16, Vector3(0, 0.12, 0.034), Color("b9ad92"), "serif_bold", _plate)
	_shape = CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(WIDE, 1.85, 0.2)
	_shape.shape = block
	_shape.position.y = -0.03
	add_child(_shape)
	# The stand and its wheel, on the towpath to the east.
	var at := Vector3(WIDE / 2.0 + 0.35, 0, 0)
	Blocks.add_box(self, "Stand", Vector3(0.2, 1.0, 0.2), at + Vector3(0, 0.5, 0), iron)
	tube([at + Vector3(0, 1.0, 0), at + Vector3(0, 2.9, 0), Vector3(WIDE / 2.0 - 0.1, 3.05, 0)] as Array[Vector3], 0.03, iron)
	_wheel = pivot(at + Vector3(0.16, 1.05, 0))
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(0, cos(i * TAU / 24.0), sin(i * TAU / 24.0)) * 0.34)
	tube(rim, 0.02, "#8f2f22 r0.5 m0.3", _wheel)
	for i: int in 3:
		box(Vector3(0.025, 0.66, 0.035), Vector3.ZERO, "#8f2f22 r0.5 m0.3", _wheel).rotation.x = i * PI / 3.0
	_handles.append(handle("", Vector3(0.45, 0.9, 0.85), at + Vector3(0.15, 1.0, 0), _on_used))
	for z: float in [-0.35, 0.35]: # For somebody in a boat.
		for i: int in 14:
			box(Vector3(0.032 if i % 2 else 0.012, 0.06, 0.012 if i % 2 else 0.032), Vector3(0.7, 2.95 - i * 0.055, z), "#54493c r0.5 m0.7").visibility_range_end = 18.0
		ball(0.06, Vector3(0.7, 2.15, z), "#8f2f22 r0.5")
		_handles.append(handle("", Vector3(0.7, 1.7, 0.3), Vector3(0.7, 1.75, z), _on_used))
	_show()


func _on_used(_player: Player) -> void:
	turn()


func turn() -> void:
	if _moving:
		return
	if open and _boat_below():
		Captions.say(self, "The boat is under it.")
		return
	_moving = true
	open = not open
	fact("sluice")
	sound("deep_gate", Vector3.ZERO, -2.0, 0.85)
	sound("deep_chain", Vector3(0, 2, 0), -5.0)
	if open:
		sound("deep_rush", Vector3.ZERO, -2.0)
		for i: int in 4:
			_waters.ripple(Vector2(global_position.x + i - 1.5, global_position.z + 0.6), 1.4)
	else:
		_waters.gates.sluice = false
		_shape.set_deferred(&"disabled", false)
	var tween := create_tween().set_parallel()
	tween.tween_property(_plate, ^"position:y", LIFT if open else 0.0, SECONDS)
	tween.tween_property(_wheel, ^"rotation:x", _wheel.rotation.x + TAU * (3.0 if open else -3.0), SECONDS)
	await tween.finished
	_moving = false
	_waters.note("sluice", open)
	_show()


func _boat_below() -> bool:
	for boat: Node in get_tree().get_nodes_in_group(FloorManager.PERSIST):
		if boat is DeepBoat:
			var off := (boat as DeepBoat).at - Vector2(global_position.x, global_position.z)
			return absf(off.x) < 2.2 and absf(off.y) < 2.2
	return false


func _show() -> void:
	_plate.position.y = LIFT if open else 0.0
	_shape.disabled = open
	_waters.gates.sluice = open
	for one: Interactable in _handles:
		one.prompt = "Lower the sluice" if open else "Raise the sluice"


func capture() -> Dictionary:
	return {"open": open}


func restore(state: Dictionary) -> void:
	open = state.open
	_show()
