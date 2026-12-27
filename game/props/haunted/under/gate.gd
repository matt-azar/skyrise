class_name HauntedGate
extends Prop
## A pair of wrought iron gates that swing into the room. Not locked, only loud.

const WIDE := 0.86
const HIGH := 2.1

@export var is_open := true

var _leaves: Array[AnimatableBody3D] = []
var _handles: Array[Interactable] = []
var _tween: Tween


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var leaf := AnimatableBody3D.new()
		leaf.sync_to_physics = false
		leaf.position = Vector3(side * WIDE, 0, 0.05)
		add_child(leaf)
		Blocks.add_shape(leaf, "Shape", Vector3(WIDE - 0.04, HIGH, 0.04), Vector3(-side * WIDE / 2.0, HIGH / 2.0, 0))
		_forge(leaf, -side)
		_leaves.append(leaf)
		_handles.append(handle("", Vector3(WIDE, 1.0, 0.12), Vector3(-side * WIDE / 2.0, 1.1, 0), func(_by: Player) -> void: _swing(not is_open), leaf))
	_swing(is_open, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, at_once := false) -> void:
	is_open = now
	for i: int in 2:
		_handles[i].prompt = "Close the gates" if now else "Open the gates"
		var turn := (1.5 if i == 1 else -1.5) if now else 0.0
		if at_once:
			_leaves[i].rotation.y = turn
			continue
		_leaves[i].collision_layer = 0 # Nobody gets shut in the hinge.
		var swing := create_tween()
		swing.tween_property(_leaves[i], ^"rotation:y", turn, 1.5).set_trans(Tween.TRANS_SINE)
		swing.tween_callback(func() -> void: _leaves[i].collision_layer = 1)
	if not at_once:
		sound("haunted_under_gate", Vector3(0, 1.2, 0), -8.0, 1.0 if now else 0.93)


## Bars, scrolls and a moth, as one mesh.
func _forge(leaf: Node3D, way: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := Blocks.material("haunted_iron")
	tool.set_material(iron)
	var bar := func(points: Array[Vector3], thick: float) -> void:
		tool.append_from(Shapes.loose(HauntedShapes.tube(PackedVector3Array(points), thick, iron, 6)), 0, Transform3D.IDENTITY)
	for y: float in [0.06, 0.16, 1.0, 1.12, 1.92]:
		bar.call([Vector3(0, y, 0), Vector3(way * (WIDE - 0.03), y, 0)] as Array[Vector3], 0.012)
	for i: int in 7:
		var x := way * (0.02 + i * (WIDE - 0.07) / 6.0)
		bar.call([Vector3(x, 0.02, 0), Vector3(x, HIGH - 0.06, 0)] as Array[Vector3], 0.016 if i in [0, 6] else 0.009)
		tool.append_from(Shapes.loose(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.02), Vector2(0.014, 0.05), Vector2(0, 0.12)]), iron, 6)), 0, Transform3D(Basis.IDENTITY, Vector3(x, HIGH - 0.08, 0)))
	for i: int in 6:
		var middle := way * (0.02 + (i + 0.5) * (WIDE - 0.07) / 6.0)
		for turn: float in [-1.0, 1.0]:
			var scroll: Array[Vector3] = []
			for j: int in 13:
				var a := j / 12.0 * TAU * 1.1
				var r := 0.052 * (1.0 - j / 15.0)
				scroll.append(Vector3(middle + turn * way * (0.004 + sin(a) * r * 0.55), 1.06 + turn * (0.052 - cos(a) * r) - turn * 0.05, 0))
			bar.call(scroll, 0.004)
	part(tool.commit(), Vector3.ZERO, leaf)
	HauntedUnder.stencil(self, "moth", Vector2(0.44, 0.44), Vector3(way * WIDE * 0.5, 1.5, 0.012), Color("6a5a3a"), leaf)
