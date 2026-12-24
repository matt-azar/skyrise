class_name CasinoNeonPaint
extends Prop
## A sign panel to be painted by hand. The pencil lines are there and the colors aren't.

const AT := Vector3(0, 1.38, 0.09)
const TILT := -0.12
## Enamels, as on the desk.
const PAINTS: Array[String] = ["#ece2c8", "#c8452f", "#dd7a2c", "#e0b040", "#2fa39b", "#23407a", "#3a1730", "#17130f"]
const NAMES: Array[String] = ["Cream", "Comet red", "Tangerine", "Desert gold", "Turquoise", "Midnight", "Plum", "Lamp black"]
const PARTS: Array[String] = ["the sky", "the sun", "the far mesa", "the near mesa", "the road", "the cactus", "the comet", "the border"]
const PLAIN := "#d8cfb8"

var colors: Array[int] = [-1, -1, -1, -1, -1, -1, -1, -1]

var _parts: Array[MeshInstance3D] = []
var _spots: Array[Vector2] = []
var _station: PropStation
var _part := 0
var _paint := 1
var _brush: Node3D
var _tip: MeshInstance3D
var _edges: MeshInstance3D
var _stroke: Tween


func _ready() -> void:
	var face := pivot(AT)
	face.rotation.x = TILT
	var shapes: Array[PackedVector2Array] = [
		_rect(-0.5, -0.36, 0.5, 0.36), _round(Vector2(0.2, 0.02), 0.13, 26),
		PackedVector2Array([Vector2(-0.5, -0.12), Vector2(-0.5, 0.0), Vector2(-0.42, 0.06), Vector2(-0.2, 0.06), Vector2(-0.14, -0.02), Vector2(0.02, -0.03), Vector2(0.08, 0.02), Vector2(0.3, 0.02), Vector2(0.36, -0.04), Vector2(0.5, -0.05), Vector2(0.5, -0.12)]),
		PackedVector2Array([Vector2(-0.5, -0.36), Vector2(-0.5, -0.09), Vector2(-0.3, -0.1), Vector2(-0.22, -0.14), Vector2(0.1, -0.13), Vector2(0.2, -0.08), Vector2(0.5, -0.07), Vector2(0.5, -0.36)]),
		PackedVector2Array([Vector2(-0.16, -0.36), Vector2(0.1, -0.135), Vector2(0.13, -0.135), Vector2(0.24, -0.36)]),
		_cactus(), _comet(), PackedVector2Array(),
	]
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in shapes.size():
		var z := 0.004 + i * 0.003
		if i < 7:
			_parts.append(part(Shapes.prism(shapes[i], 0.004, null), Vector3(0, 0, z), face))
			var closed := PackedVector3Array()
			for point: Vector2 in shapes[i]:
				closed.append(Vector3(point.x, point.y, z + 0.003))
			closed.append(closed[0])
			lines.append_from(Shapes.loose(Shapes.tube(closed, 0.0016, null, 4)), 0, Transform3D.IDENTITY)
			_spots.append(_middle(shapes[i]))
	_spots[0] = Vector2(-0.05, 0.24)
	_spots[3] = Vector2(0.38, -0.22)
	var border := SurfaceTool.new()
	border.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bar: Array in [[Vector3(1.06, 0.05, 0.02), Vector3(0, 0.375, 0)], [Vector3(1.06, 0.05, 0.02), Vector3(0, -0.375, 0)], [Vector3(0.05, 0.8, 0.02), Vector3(-0.52, 0, 0)], [Vector3(0.05, 0.8, 0.02), Vector3(0.52, 0, 0)]]:
		border.append_from(Shapes.loose(Blocks.box_mesh(bar[0], "#ffffff")), 0, Transform3D(Basis.IDENTITY, bar[1]))
	_parts.append(part(border.commit(), Vector3(0, 0, 0.02), face))
	_spots.append(Vector2(0.52, 0.0))
	lines.set_material(Blocks.material("#4a4640 r0.9"))
	_edges = part(lines.commit(), Vector3.ZERO, face)
	_brush = pivot(Vector3.ZERO, face)
	var handle_part := cylinder(0.006, 0.17, Vector3(0.055, -0.07, 0.07), "#7a4a24 r0.4", _brush)
	handle_part.rotation = Vector3(0.7, 0, 0.7)
	_tip = ball(0.016, Vector3(0, 0, 0.012), "#c8452f r0.3", _brush)
	_brush.visible = false
	_station = station("Paint the panel", "A and D: move the brush.  W and S: change color.  Space: paint", Vector3(1.1, 0.8, 0.14), AT + Vector3(0, 0, 0.02), Vector3(0, 1.5, 1.15), AT)
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		_brush.visible = true
		_aim())
	_station.finished.connect(func() -> void: _brush.visible = false)
	_station.pressed.connect(_on_pressed)
	remember()
	_show()


func _on_pressed(event: InputEvent) -> void:
	var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var pot := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
	if across != 0:
		_part = posmod(_part + across, PARTS.size())
		_aim()
	elif pot != 0:
		_paint = posmod(_paint + pot, PAINTS.size())
		sound("casino_neon_dip", AT, -8.0)
		_aim()
	elif event.is_action_pressed(&"fire"):
		colors[_part] = _paint
		sound("casino_neon_brush", AT, -4.0, randf_range(0.92, 1.08))
		_show()
		if _stroke != null:
			_stroke.kill()
		_stroke = create_tween()
		var home := Vector3(_spots[_part].x, _spots[_part].y, 0.04)
		for way: float in [-0.07, 0.07, -0.05, 0.0]:
			_stroke.tween_property(_brush, "position", home + Vector3(way, way * 0.4, 0), 0.11)
		if not colors.has(-1):
			Captions.say(self, "Finished. It would stop a car.", 3.5)
			fact("neon_panel")


func _aim() -> void:
	_brush.position = Vector3(_spots[_part].x, _spots[_part].y, 0.04)
	_tip.material_override = Blocks.material(PAINTS[_paint] + " r0.25")
	Captions.say(self, "%s, for %s." % [NAMES[_paint], PARTS[_part]], 30.0)


func _show() -> void:
	for i: int in _parts.size():
		_parts[i].material_override = Blocks.material((PAINTS[colors[i]] + " r0.28") if colors[i] >= 0 else PLAIN + " r0.9")


static func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _round(center: Vector2, radius: float, sides: int) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in sides:
		made.append(center + Vector2.from_angle(TAU * i / sides) * radius)
	return made


static func _middle(shape: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point: Vector2 in shape:
		sum += point
	return sum / maxf(shape.size(), 1.0)


static func _cactus() -> PackedVector2Array:
	var half := PackedVector2Array([Vector2(-0.36, -0.3), Vector2(-0.36, -0.13), Vector2(-0.42, -0.13), Vector2(-0.435, -0.11), Vector2(-0.435, 0.0), Vector2(-0.42, 0.015), Vector2(-0.405, 0.0), Vector2(-0.405, -0.095),
			Vector2(-0.36, -0.095), Vector2(-0.36, 0.13), Vector2(-0.335, 0.155), Vector2(-0.31, 0.13), Vector2(-0.31, -0.05), Vector2(-0.265, -0.05), Vector2(-0.265, 0.05), Vector2(-0.25, 0.065), Vector2(-0.235, 0.05),
			Vector2(-0.235, -0.07), Vector2(-0.25, -0.085), Vector2(-0.31, -0.085), Vector2(-0.31, -0.3)])
	return half


static func _comet() -> PackedVector2Array:
	var made := PackedVector2Array()
	var center := Vector2(-0.06, 0.2)
	for i: int in 9: # The head, open on the side of the tail.
		made.append(center + Vector2.from_angle(lerpf(2.3, 5.4, i / 8.0)) * 0.05)
	made.append_array(PackedVector2Array([Vector2(0.36, 0.22), Vector2(0.24, 0.235), Vector2(0.42, 0.29), Vector2(0.24, 0.275), Vector2(0.33, 0.33)]))
	return made


func capture() -> Dictionary:
	return {"colors": Array(colors)}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("colors", [])
	for i: int in colors.size():
		colors[i] = clampi(int(kept[i]) if i < kept.size() else -1, -1, PAINTS.size() - 1)
	_show()
