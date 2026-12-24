class_name HauntedWashing
extends HauntedProp
## The washing on its line by the furnace. It dries in the furnace's heat, and
## when nobody is looking the nightgown has somebody in it.

const HEIGHT := 2.32
const SHADER := "cloth.gdshader"

var heat := 0.0
var is_worn := false

var _gown: ShaderMaterial
var _cloths: Array[ShaderMaterial] = []


func _ready() -> void:
	tube([Vector3(-2.7, HEIGHT + 0.06, 0), Vector3(-1.3, HEIGHT - 0.01, 0), Vector3(0, HEIGHT - 0.03, 0), Vector3(1.3, HEIGHT - 0.01, 0), Vector3(2.7, HEIGHT + 0.06, 0)], 0.006, "#a89468 r0.95")
	_hang("", Vector2(1.25, 1.2), -1.75)
	_gown = _hang("nightgown", Vector2(1.0, 1.36), -0.45)
	_hang("stockings", Vector2(0.4, 0.82), 0.42)
	_hang("stockings", Vector2(0.4, 0.82), 0.9, Color(0.12, 0.11, 0.13))
	_hang("", Vector2(0.8, 0.7), 1.65, Color(0.85, 0.8, 0.82))
	for i: int in 9:
		var peg := box(Vector3(0.012, 0.07, 0.014), Vector3([-2.3, -1.2, -0.65, -0.25, 0.3, 0.52, 0.85, 1.3, 2.0][i], HEIGHT - 0.01, 0), "haunted_boards")
		peg.rotation.z = 0.1 * sin(i * 3.0)
	handle("Feel the washing", Vector3(3.8, 1.0, 0.16), Vector3(-0.2, HEIGHT - 0.6, 0), _on_felt)
	HauntedHouse.behind_back(self, 5.0, Vector3(-0.45, HEIGHT - 0.6, 0), _dress)
	FloorManager.when_complete(_listen)


func set_worn(now: bool) -> void:
	is_worn = now
	_gown.set_shader_parameter(&"fill", 1.0 if now else 0.0)


func _listen() -> void:
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"heat":
				heat = about.level
				for cloth: ShaderMaterial in _cloths:
					cloth.set_shader_parameter(&"sway", 0.25 + heat))


func _dress() -> void:
	if HauntedUnder.near(self, 14.0):
		set_worn(not is_worn and heat > 0.3)


func _on_felt(_player: Player) -> void:
	if is_worn:
		set_worn(false)
		sound("curtain", Vector3(-0.45, HEIGHT - 0.6, 0), -12.0, 1.4)
		Captions.say(self, "It is only hot air. It lets go of your hand.")
	else:
		Captions.say(self, "Nearly dry. It has been nearly dry since 1931." if heat > 0.45 else "Cold and damp. The furnace wants feeding.")


func _hang(picture: String, size: Vector2, x: float, tint := Color(0.9, 0.87, 0.8)) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(HauntedUnder.FOLDER + SHADER) as Shader
	made.set_shader_parameter(&"tint", tint)
	made.set_shader_parameter(&"high", size.y)
	made.set_shader_parameter(&"own", x * 3.0)
	if not picture.is_empty():
		made.set_shader_parameter(&"cut", load(HauntedUnder.PAINT + picture + ".png"))
		made.set_shader_parameter(&"is_cut", true)
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = size
	sheet.subdivide_width = 14
	sheet.subdivide_depth = 14
	sheet.material = made
	part(sheet, Vector3(x, HEIGHT - 0.02 - size.y / 2.0, 0))
	_cloths.append(made)
	return made
