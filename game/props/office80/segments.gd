class_name Office80Segments
extends MultiMeshInstance3D
## Glowing seven-part digits, as on calculators and copiers. The origin is the
## middle of the row and it faces +Z.

## Which bars are lit: top, upper right, lower right, bottom, lower left, upper left, middle.
const SHAPES: Dictionary[String, String] = {
	"0": "1111110", "1": "0110000", "2": "1101101", "3": "1111001", "4": "0110011", "5": "1011011",
	"6": "1011111", "7": "1110000", "8": "1111111", "9": "1111011", "-": "0000001", " ": "0000000",
	"E": "1001111", "r": "0000101", "o": "0011101", "J": "0111100", "P": "1100111", "H": "0110111", "_": "0001000",
}

var _digits := 0
var _on: Color
var _off: Color

static var _bar: ArrayMesh


func _init(digits: int, height: float, on: Color) -> void:
	_digits = digits
	_on = on.srgb_to_linear() * 1.6
	_off = on.srgb_to_linear() * 0.02
	if _bar == null:
		_bar = _bar_mesh()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	material_override = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _bar
	multimesh.instance_count = digits * 8
	var tall := height / 2.0
	var wide := height * 0.5
	var step := height * 0.78
	var thick := height * 0.1
	for i: int in digits:
		var middle := (i - (digits - 1) / 2.0) * step
		var places: Array[Vector3] = [ # x, y and 1 for upright.
			Vector3(0, tall, 0), Vector3(wide / 2, tall / 2, 1), Vector3(wide / 2, -tall / 2, 1), Vector3(0, -tall, 0),
			Vector3(-wide / 2, -tall / 2, 1), Vector3(-wide / 2, tall / 2, 1), Vector3.ZERO, Vector3(wide * 0.78, -tall, 2),
		]
		for j: int in 8:
			var at := places[j]
			var long := tall * 0.9 if at.z == 1 else (wide * 0.88 if at.z == 0 else thick * 1.5)
			var turn := Basis(Vector3.BACK, PI / 2.0 if at.z == 1 else 0.0) * Basis.from_scale(Vector3(long, thick * (1.5 if at.z == 2 else 1.0), 1))
			var lean := Basis(Vector3.RIGHT, Vector3(0.12, 1, 0), Vector3.BACK)
			multimesh.set_instance_transform(i * 8 + j, Transform3D(lean * turn, Vector3(middle + at.x + at.y * 0.12, at.y, 0)))
	show_text("")


## Shows text pushed to the right. A period lights the point of the digit before it.
func show_text(text: String) -> void:
	var cells: PackedStringArray = []
	var points: PackedInt32Array = []
	for letter: String in text:
		if letter == "." and not cells.is_empty():
			points[-1] = 1
		else:
			cells.append(letter)
			points.append(0)
	var first := _digits - cells.size()
	for i: int in _digits:
		var from := i - first
		var lit: String = SHAPES.get(cells[from], "0000000") if from >= 0 else "0000000"
		for j: int in 7:
			multimesh.set_instance_color(i * 8 + j, _on if lit[j] == "1" else _off)
		multimesh.set_instance_color(i * 8 + 7, _on if from >= 0 and points[from] == 1 else _off)


static func _bar_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around: Array[Vector2] = [Vector2(-0.5, 0), Vector2(-0.38, 0.5), Vector2(0.38, 0.5), Vector2(0.5, 0), Vector2(0.38, -0.5), Vector2(-0.38, -0.5)]
	for i: int in range(1, 5):
		for point: Vector2 in [around[0], around[i], around[i + 1]]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(point.x, point.y, 0))
	return tool.commit()
