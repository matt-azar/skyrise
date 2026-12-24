extends Prop
## A pair of heavy curtains on a rail, open or drawn. The prop's middle is on
## the wall and the cloth hangs in front, toward +Z.

@export var wide := 5.4
@export var tall := 2.95
@export var material := "#1f4a4c r0.95"

const PLEATS := 17

var drawn := false

var _halves: Array[Node3D] = []


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * wide / 2.0, 0, 0.13))
		var cloth := part(_pleated(-side), Vector3.ZERO, half)
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_halves.append(half)
		var pull := handle("", Vector3(0.5, tall, 0.2), Vector3(-side * 0.3, tall / 2.0, 0), func(_player: Player) -> void: _draw(not drawn), half)
		pull.name = "Pull"
	_place(false, true)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	_place(bool(state), true)


func _draw(now: bool) -> void:
	sound("radio_curtain", Vector3(0, 2.2, 0.2), -7.0)
	_place(now, false)


func _place(now: bool, instant: bool) -> void:
	drawn = now
	for half: Node3D in _halves:
		(half.get_node(^"Pull") as Interactable).prompt = "Open the curtains" if drawn else "Draw the curtains"
		var goal := 1.0 if drawn else 0.24
		if instant:
			half.scale.x = goal
		else:
			create_tween().tween_property(half, "scale:x", goal, 1.1).set_trans(Tween.TRANS_SINE)


## Half the cloth, `way` from its end, as one wavy sheet with a hem.
func _pleated(way: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := Blocks.paint(material).duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	var steps := PLEATS * 8
	var width := wide / 2.0 + 0.03
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for i: int in steps + 1:
		var along := float(i) / steps
		var turn := along * PLEATS * TAU
		points.append(Vector3(way * along * width, 0, sin(turn) * 0.042))
		normals.append(Vector3(-way * cos(turn) * 0.9, 0, 0.5).normalized())
	for i: int in steps:
		var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
		if way > 0.0: # Godot's front faces wind clockwise.
			corners.reverse()
		for corner: Vector2i in corners:
			var at := points[i + corner.x]
			# Gathered a little at the top.
			tool.set_normal(normals[i + corner.x])
			tool.add_vertex(Vector3(at.x, 0.03 if corner.y == 0 else tall, at.z * (1.25 if corner.y == 0 else 0.7)))
	return tool.commit()
