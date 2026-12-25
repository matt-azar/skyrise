class_name CathedralGlassLight
extends Prop
## The colored light that the windows throw on the floors and piers: one mesh and one soft
## picture for all of them. tools/cathedral/glass_workshop.py decides where it falls.
##
## The origin is at [0, 0] of the plan, on the nave's floor.

const DATA := "res://data/cathedral/glass_light.json"
const PICTURE := "res://art/pictures/cathedral_glass/light.jpg"
const AROUND := 10 ## Steps round a pier.


func _ready() -> void:
	var data := Building.read_json(DATA)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for quad: Dictionary in data.get("quads", []):
		var corners: Array[Vector3] = []
		for at: Array in quad.at:
			corners.append(Vector3(float(at[0]), float(at[1]), float(at[2])))
		lay(tool, corners, _cell(quad.uv), float(quad.strength))
	for sleeve: Dictionary in data.get("sleeves", []):
		_wrap(tool, sleeve)
	var mesh := part(tool.commit(), Vector3.ZERO)
	mesh.name = "Light"
	mesh.material_override = paint(load(PICTURE) as Texture2D)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


static func paint(picture: Texture2D, blur := 0.0) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/cathedral/glass_light.gdshader")
	made.set_shader_parameter(&"light", picture)
	made.set_shader_parameter(&"blur", blur)
	return made


func _cell(uv: Array) -> Rect2:
	return Rect2(float(uv[0]), float(uv[1]), float(uv[2]) - float(uv[0]), float(uv[3]) - float(uv[1]))


## A pool of light. The corners go round from the picture's lower left.
static func lay(tool: SurfaceTool, corners: Array[Vector3], uv: Rect2, strength: float) -> void:
	var places: Array[Vector2] = [Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color(strength, strength, strength))
		tool.set_uv(places[i])
		tool.add_vertex(corners[i])


## Light on the south side of a round pier.
func _wrap(tool: SurfaceTool, sleeve: Dictionary) -> void:
	var uv := _cell(sleeve.uv)
	var at := Vector3(float(sleeve.at[0]), 0, float(sleeve.at[1]))
	var r := float(sleeve.r)
	for i: int in AROUND:
		var ends: Array[float] = [float(i) / AROUND, float(i + 1) / AROUND]
		var corners: Array[Vector3] = []
		for t: float in ends:
			var angle := lerpf(-1.25, 1.25, t)
			for y: float in [float(sleeve.low), float(sleeve.high)]:
				corners.append(at + Vector3(sin(angle) * r, y, cos(angle) * r))
		for j: int in [0, 2, 3, 0, 3, 1]:
			var t := ends[j / 2]
			var strength := float(sleeve.strength) * sin(t * PI)
			tool.set_color(Color(strength, strength, strength))
			tool.set_uv(Vector2(lerpf(uv.position.x, uv.end.x, t), uv.position.y if j % 2 == 1 else uv.end.y))
			tool.add_vertex(corners[j])
