class_name HauntedStudyMoth
extends Node3D
## A moth with its wings spread, head toward -Z. A live one can fly.

const SHEET := "moths.png"

var alive := false

var _wings: Array[Node3D] = []
var _beat := 0.0
var _speed := 3.0
var _reach := 0.35

static var _paints: Dictionary[int, StandardMaterial3D] = {}


## `which` is its place on the sheet, from 0. The first is the house's own.
static func add_to(parent: Node3D, which: int, at: Vector3, wide := 0.1) -> HauntedStudyMoth:
	var moth := HauntedStudyMoth.new()
	moth.position = at
	parent.add_child(moth)
	moth._build(which, wide)
	return moth


func _build(which: int, wide: float) -> void:
	if not _paints.has(which):
		var paint := HauntedStudy.paint(SHEET, 0.95)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.4
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paints[which] = paint
	for side: int in 2:
		var hinge := Node3D.new()
		add_child(hinge)
		var u := (which % 4 + side * 0.5) / 4.0
		var v := floorf(which / 4.0) / 2.0
		var from := -wide / 2.0 if side == 0 else 0.0
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
		for corner: Vector2 in corners:
			tool.set_uv(Vector2(u + corner.x / 8.0, v + corner.y / 2.0))
			tool.add_vertex(Vector3(from + corner.x * wide / 2.0, 0, (corner.y - 0.5) * wide))
		var wing := MeshInstance3D.new()
		wing.mesh = tool.commit()
		wing.material_override = _paints[which]
		wing.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		wing.visibility_range_end = 12.0
		hinge.add_child(wing)
		_wings.append(hinge)
	var body := MeshInstance3D.new()
	body.mesh = HauntedShapes.sphere(Vector3(0.09, 0.08, 0.36) * wide, Blocks.material("#4a3a2c r1"), 10)
	body.position.z = 0.02 * wide
	body.visibility_range_end = 8.0
	add_child(body)
	_fold(0.08)


## Wings raised by an angle, in radians.
func _fold(angle: float) -> void:
	_wings[0].rotation.z = -angle
	_wings[1].rotation.z = angle


## Slow and small at rest, quick and wide in the air.
func flutter(speed: float, reach: float) -> void:
	alive = true
	_speed = speed
	_reach = reach


func _process(delta: float) -> void:
	if not alive or not is_visible_in_tree():
		return
	_beat += delta * _speed
	_fold(0.1 + _reach * (0.5 + 0.5 * sin(_beat)))
