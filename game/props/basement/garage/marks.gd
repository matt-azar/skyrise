class_name GarageMarks
extends Prop
## Everything painted, spilled or worn into one deck of the garage: bay lines,
## numbers, arrows, bands on the columns, oil. tools/floors/basement_garage_marks.py
## writes the list. Drawn as a few large meshes, so it costs almost nothing.

const DATA := "res://data/garage/marks.json"
const ACROSS := 8 # Cells in a row of the sheet.
const SHADE := 41
const CHUNK := 26.0

@export var deck := "b1"

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://game/props/basement/garage/marks.gdshader")
		_material.set_shader_parameter(&"sheet", load("res://art/textures/garage/marks.png"))
		_material.set_shader_parameter(&"grain", load("res://art/textures/garage/grain.webp"))
	return _material


## Adds one mark. `right` and `up` reach from its middle to its edges.
static func quad(tool: SurfaceTool, cell: int, color: Color, middle: Vector3, right: Vector3, up: Vector3) -> void:
	var corner := Vector2(cell % ACROSS, cell / ACROSS)
	tool.set_color(color)
	for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var inset := 0.012 # Keeps neighbours in the sheet from leaking in.
		tool.set_uv((corner + Vector2(lerpf(inset, 1.0 - inset, step.x), lerpf(inset, 1.0 - inset, step.y))) / ACROSS)
		tool.add_vertex(middle + right * (step.x * 2 - 1) - up * (step.y * 2 - 1))


func _ready() -> void:
	var data: Dictionary = Building.read_json(DATA)
	var tools: Dictionary[Vector2i, SurfaceTool] = {}
	var tints: Array[Color] = []
	for tint: Array in data.tints:
		tints.append(Color(tint[0] / 4.0, tint[1] / 4.0, tint[2] / 4.0, tint[3]))
	for mark: Array in data[deck]:
		var middle := Vector3(mark[2], mark[3], mark[4])
		var chunk := Vector2i(floori(middle.x / CHUNK), floori(middle.z / CHUNK))
		if not tools.has(chunk):
			tools[chunk] = SurfaceTool.new()
			tools[chunk].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[chunk].set_material(material())
		quad(tools[chunk], int(mark[0]), tints[int(mark[1])], middle, Vector3(mark[5], mark[6], mark[7]), Vector3(mark[8], mark[9], mark[10]))
	for chunk: Vector2i in tools:
		var made := part(tools[chunk].commit(), Vector3.ZERO)
		made.name = "Marks_%d_%d" % [chunk.x, chunk.y]
		made.visibility_range_end = 0.0
		made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
