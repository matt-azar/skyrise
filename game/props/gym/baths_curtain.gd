extends Prop
## A shower curtain that slides on its rail.

@export var width := 1.0
@export var drawn := false
@export var color := "#f1ece0 r0.75"
@export var stripe := "#3f8f5f r0.75"

const HIGH := 1.62

var _cloth: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_cloth = pivot(Vector3(-width / 2.0, 2.0, 0))
	for band: Array in [[0.0, 1.1, color], [1.1, 1.32, stripe], [1.32, HIGH, color]]:
		part(_folds(band[0], band[1], band[2]), Vector3.ZERO, _cloth)
	_handle = handle("", Vector3(0.3, 1.4, 0.1), Vector3.ZERO, func(_player: Player) -> void:
		drawn = not drawn
		sound("hotel_curtain", Vector3(0, 1.9, 0), -13.0, 1.3)
		create_tween().tween_property(_cloth, "scale:x", _gathered(), 0.6).set_trans(Tween.TRANS_SINE)
		_show())
	_cloth.scale.x = _gathered()
	_show()


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	drawn = bool(state)
	_cloth.scale.x = _gathered()
	_show()


func _gathered() -> float:
	return 1.0 if drawn else 0.2


func _show() -> void:
	_handle.prompt = "Open the curtain" if drawn else "Draw the curtain"
	_handle.position = Vector3(-width / 2.0 + (0.5 if drawn else 0.12) * width, 1.2, 0)


## A pleated strip between two depths below the rail, seen from both sides.
func _folds(top: float, bottom: float, paint: String) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := Blocks.paint(paint).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	const STEPS := 48
	for i: int in STEPS:
		var a := float(i) / STEPS
		var b := float(i + 1) / STEPS
		for corner: Array in [[a, top], [b, top], [b, bottom], [a, top], [b, bottom], [a, bottom]]:
			var u: float = corner[0]
			var turn := u * TAU * 7.0
			var deep := 0.018 + 0.012 * float(corner[1])
			tool.set_normal(Vector3(-cos(turn) * 0.8, 0, 0.6))
			tool.add_vertex(Vector3(u * width, -float(corner[1]), sin(turn) * deep))
	return tool.commit()
