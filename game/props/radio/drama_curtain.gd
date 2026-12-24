extends Prop
## Heavy curtains on a brass track, drawn by a cord at their right.

const DEPTH := 0.065
const GATHERED := 0.3 # How much of its width an open curtain keeps.

@export var id := "curtain"
@export var width := 7.6
@export var height := 2.75
@export var fabric := "radio_teal"
@export var trim := "#c79a4a r0.5"
@export var starts_open := false
@export var cord := true
## A gathered strip across the top, with a fringe.
@export var valance := 0.0

var is_open := false

var _halves: Array[Node3D] = []
var _pull: Interactable
var _tassel: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * width / 2.0, 0, 0))
		var cloth := _pleats(width / 2.0 + 0.04, height, roundi(width * 1.5), fabric, DEPTH)
		part(cloth, Vector3(0, height, 0), half).scale.x = -side
		var hem := _pleats(width / 2.0 + 0.04, 0.05, roundi(width * 1.5), trim, DEPTH + 0.004)
		part(hem, Vector3(0, 0.13, 0), half).scale.x = -side
		_halves.append(half)
	if valance > 0.0:
		var top := _pleats(width + 0.3, valance, roundi(width * 5.0), fabric, 0.035)
		part(top, Vector3(-width / 2.0 - 0.15, height + 0.12, 0.13))
		var fringe := _pleats(width + 0.3, 0.07, roundi(width * 5.0), trim, 0.04)
		part(fringe, Vector3(-width / 2.0 - 0.15, height + 0.12 - valance, 0.13))
	if cord:
		_tassel = pivot(Vector3(width / 2.0 + 0.12, 0, 0.09))
		cylinder(0.007, height - 1.0, Vector3(0, (height + 1.0) / 2.0, 0), "#c79a4a r0.8", _tassel)
		var knot: Array[Vector2] = [Vector2(0, 0), Vector2(0.028, 0), Vector2(0.03, 0.02), Vector2(0.018, 0.1), Vector2(0.022, 0.12), Vector2(0.018, 0.145), Vector2(0, 0.15)]
		lathe(knot, Vector3(0, 0.87, 0), "#c79a4a r0.8", _tassel)
		_pull = handle("", Vector3(0.16, 0.9, 0.16), Vector3(0, 1.2, 0), func(_player: Player) -> void: _draw_it(not is_open), _tassel)
	_draw_it(starts_open, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_draw_it(bool(state), true)


func _draw_it(open: bool, instant := false) -> void:
	is_open = open
	if _pull != null:
		_pull.prompt = "Close the curtain" if open else "Open the curtain"
	var wide := GATHERED if open else 1.0
	if _tween != null:
		_tween.kill()
	if instant:
		for half: Node3D in _halves:
			half.scale.x = wide
		return
	sound("radio_drapes", Vector3(0, height * 0.7, 0.1), -3.0, randf_range(0.95, 1.05))
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for half: Node3D in _halves:
		_tween.tween_property(half, "scale:x", wide, 1.6)
	if _tassel != null:
		_tween.tween_property(_tassel, "position:y", -0.14, 0.4)
		_tween.tween_property(_tassel, "position:y", 0.0, 0.8).set_delay(0.5)


## Cloth hanging down from y = 0 and running toward +X, seen from both sides.
static func _pleats(wide: float, tall: float, folds: int, material: String, depth: float) -> ArrayMesh:
	const EACH := 8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := (Blocks.material(material) as StandardMaterial3D).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	var columns := folds * EACH
	var last := Vector3.ZERO
	var last_normal := Vector3.ZERO
	for i: int in columns + 1:
		var turn := TAU * float(i) / EACH
		# Every third fold is a little shallower, as cloth is.
		var deep := depth * (0.8 + 0.2 * sin(floorf(float(i) / EACH) * 2.1))
		var at := Vector3(wide * i / columns, 0, sin(turn) * deep)
		var slope := cos(turn) * deep * TAU / EACH * columns / wide
		var normal := Vector3(-slope, 0, 1).normalized()
		if i > 0:
			var down := Vector3.DOWN * tall
			for corner: Array in [[last, last_normal], [at, normal], [at + down, normal], [last, last_normal], [at + down, normal], [last + down, last_normal]]:
				tool.set_normal(corner[1])
				tool.add_vertex(corner[0])
		last = at
		last_normal = normal
	return tool.commit()
