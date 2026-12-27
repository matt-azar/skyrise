class_name CathedralPipesReservoir
extends Prop
## A reservoir: a weighted lid on folding ribs that floats on the wind. Its size is of the lid and the height it
## rises. The notes make it dip.

@export var size := Vector3(3.0, 0.75, 1.7)
@export var folds := 2
## Its bottom, over the prop's origin.
@export var base := 0.34
@export var weights := 6
## A ladder scale at the front that shows how full it is.
@export var scale_mark := false
## The great one in the engine room has a sculpted lid, weights and folds.
@export var sculpted := false

const LEATHER := "#c9b48c r0.85"
const FOLD := "#8a6a45 r0.7"

var _air := 1.0
var _dip := 0.0
var _lid: Node3D
var _ribs: MeshInstance3D
var _pointer: Node3D
var _move: Tween


func _ready() -> void:
	_ribs = part(CathedralPipesKit.engine("pleats") if sculpted else _pleats(), Vector3(0, base, 0))
	_lid = pivot(Vector3.ZERO)
	if sculpted:
		part(CathedralPipesKit.engine("lid"), Vector3.ZERO, _lid)
	else:
		rounded(Vector3(size.x, 0.05, size.z), 0.01, Vector3(0, 0.025, 0), FOLD, _lid)
	var iron: Array[Transform3D] = []
	for i: int in (0 if sculpted else weights):
		var across := (float(i % maxi(1, ceili(weights / 2.0))) + 0.5) / ceilf(weights / 2.0) - 0.5
		var deep := 0.22 if i * 2 < weights else -0.22
		iron.append(Transform3D(Basis(Vector3.UP, 0.12 * sin(i * 5.1)), Vector3(across * size.x * 0.86, 0.05, deep * size.z)))
	if not iron.is_empty():
		var block := Shapes.prism(PackedVector2Array([Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.15, 0.09), Vector2(-0.15, 0.09)]), 0.2, Blocks.material("#3a3c40 r0.7 m0.4"))
		CathedralPipesKit.many(_lid, block, iron)
	if scale_mark:
		_make_scale()
	var wind := CathedralPipesKit.wind(self)
	if wind == null:
		FloorManager.when_complete(_join)
	else:
		_join()
	_show(1.0)


func _join() -> void:
	var wind := CathedralPipesKit.wind(self)
	if wind == null:
		return
	wind.air_changed.connect(func(air: float) -> void:
		_air = air
		_settle(0.55))
	_air = wind.air
	_show(_level())
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(_on_news)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"organ_note" and _air > 0.02:
		_dip = clampf(_dip + (0.03 if bool(about.get("down", false)) else -0.03), 0.0, 0.18)
		_settle(0.25)


func _level() -> float:
	return clampf(_air - _dip * _air, 0.0, 1.0)


func _settle(seconds: float) -> void:
	if is_equal_approx(_level(), _lid.get_meta(&"level", -1.0)):
		return
	if _move != null:
		_move.kill()
	_move = create_tween()
	_move.tween_method(_show, float(_lid.get_meta(&"level", 1.0)), _level(), seconds).set_trans(Tween.TRANS_SINE)


func _show(level: float) -> void:
	_lid.set_meta(&"level", level)
	var high := size.y * (0.16 + 0.84 * level)
	_ribs.scale.y = high
	_lid.position.y = base + high
	if _pointer != null:
		_pointer.position.y = base + high + 0.02


## Ribs that fold in and out, 1 m high, to be squeezed.
func _pleats() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in folds * 2:
		var low := float(i) / (folds * 2)
		var high := float(i + 1) / (folds * 2)
		var here := 0.0 if i % 2 == 0 else 0.13
		var there := 0.13 - here
		for side: int in 4:
			var turn := Basis(Vector3.UP, PI / 2.0 * side)
			var wide := (size.x if side % 2 == 0 else size.z) / 2.0
			var deep := (size.z if side % 2 == 0 else size.x) / 2.0
			var a := turn * Vector3(-wide + here, low, deep - here)
			var b := turn * Vector3(wide - here, low, deep - here)
			var c := turn * Vector3(wide - there, high, deep - there)
			var d := turn * Vector3(-wide + there, high, deep - there)
			var out := turn * Vector3(0, 0.55 if there > here else -0.55, 1).normalized()
			for corner: Vector3 in [a, c, b, a, d, c]:
				tool.set_normal(out)
				tool.add_vertex(corner)
	tool.set_material(Blocks.material(LEATHER))
	return tool.commit()


func _make_scale() -> void:
	var x := size.x / 2.0 - 0.2
	var front := size.z / 2.0 + 0.06
	box(Vector3(0.07, size.y + 0.25, 0.02), Vector3(x, base + size.y / 2.0 + 0.1, front), "#dccfae r0.9")
	for i: int in 11:
		box(Vector3(0.05 if i % 5 == 0 else 0.03, 0.006, 0.004), Vector3(x, base + size.y * (0.16 + 0.084 * i) + 0.02, front + 0.012), "#2a2622 r0.9")
	_pointer = pivot(Vector3(x, 0, front + 0.02))
	box(Vector3(0.16, 0.014, 0.012), Vector3(-0.05, 0, 0), "#7d1d2a r0.5", _pointer)
