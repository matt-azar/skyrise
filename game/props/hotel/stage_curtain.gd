class_name HotelStageCurtain
extends Prop
## The curtain across the front of the stage. The rope backstage draws it.
## The origin is on the stage floor, and it faces the room along +Z.

const GROUP := &"hotel_stage_curtain"
const FOLDS := 15
const SECONDS := 2.4

@export var wide := 5.5
@export var high := 3.05

var is_open := true

var _sides: Array[MultiMeshInstance3D] = []
var _part := 1.0
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	tube([Vector3(-wide / 2.0, high + 0.02, 0), Vector3(wide / 2.0, high + 0.02, 0)], 0.015, "hotel_gold")
	var fold := SurfaceTool.new()
	fold.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(1.0, 0.05), Vector2(0.8, 1.6), Vector2(0.7, high)]), Blocks.material("hotel_velvet_red"), 10)), 0, Transform3D.IDENTITY)
	var mesh := fold.commit()
	fold = SurfaceTool.new()
	fold.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(1.04, 0.03), Vector2(1.03, 0.16)]), Blocks.material("hotel_gold"), 10)), 0, Transform3D.IDENTITY)
	mesh = fold.commit(mesh)
	mesh.surface_set_material(0, Blocks.material("hotel_velvet_red"))
	mesh.surface_set_material(1, Blocks.material("hotel_gold"))
	for side: int in 2:
		var folds := MultiMeshInstance3D.new()
		folds.multimesh = MultiMesh.new()
		folds.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		folds.multimesh.mesh = mesh
		folds.multimesh.instance_count = FOLDS
		folds.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(folds)
		_sides.append(folds)
	_draw(1.0)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_draw(1.0 if is_open else 0.0)


func pull() -> void:
	is_open = not is_open
	sound("hotel_curtain", Vector3(0, 2.4, 0), -4.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_draw, _part, 1.0 if is_open else 0.0, SECONDS)


## 1 is open, 0 is drawn across.
func _draw(open: float) -> void:
	_part = open
	var half := lerpf(wide / 2.0 + 0.04, 0.42, open)
	var gap := half / FOLDS
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		for i: int in FOLDS:
			var x := way * (wide / 2.0 - gap * (i + 0.5))
			var thick := Basis.from_scale(Vector3(maxf(gap * 0.72, 0.028), 1, 0.05 + 0.02 * open))
			_sides[side].multimesh.set_instance_transform(i, Transform3D(thick, Vector3(x, 0, 0.025 if i % 2 == 0 else -0.025)))
