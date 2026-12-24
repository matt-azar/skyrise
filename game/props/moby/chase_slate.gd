class_name MobyChaseSlate
extends Prop
## The ship-keeper's slate by the south boat. It keeps the three days of the chase, each
## with a chalk whale once it is done, and says which one the boat lowers for next.

const CHALK := Color(0.86, 0.86, 0.82)
const FAINT := Color(0.52, 0.54, 0.53)
const NAMES: Array[String] = ["", "First Day", "Second Day", "Third Day"]
const FACE := 0.022 # How far the slate's face is before the origin

var _names: Array[Label3D] = []
var _whales: Array[Node3D] = []
var _pointer: Label3D
var _choice: Interactable


func _ready() -> void:
	words("Lowering for him", 0.040, Vector3(0, 0.485, FACE), CHALK, "hand")
	box(Vector3(0.36, 0.0025, 0.001), Vector3(0, 0.452, FACE), "#a9aaa4 r0.95")
	for day: int in [1, 2, 3]:
		var y := 0.505 - 0.105 * day
		var label := words(NAMES[day], 0.050, Vector3(-0.135, y, FACE), CHALK, "hand")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_names.append(label)
		var whale := part(_chalk_whale(), Vector3(0.150, y - 0.004, FACE))
		whale.rotation.z = [0.05, -0.04, 0.09][day - 1]
		_whales.append(whale)
	_pointer = words("→", 0.05, Vector3(-0.168, 0, FACE), CHALK, "serif")
	_choice = handle("", Vector3(0.46, 0.60, 0.10), Vector3(0, 0.30, 0.0), _next)
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(_show)
		ship.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"chase_day":
				_show())
	_show()


func _next(_by: Player) -> void:
	var ship := Pequod.of(self)
	if ship == null:
		return
	ship.memory["chase_next"] = MobyChaseBoat.next_day(self) % 3 + 1
	sound("moby_chase_chalk", Vector3(0, 0.3, 0.05), -4.0, randf_range(0.92, 1.08))
	_show()


func _show() -> void:
	var chosen := MobyChaseBoat.next_day(self)
	for day: int in [1, 2, 3]:
		_whales[day - 1].visible = MobyChaseBoat.is_done(self, day)
		_names[day - 1].modulate = CHALK if day == chosen else FAINT
	_pointer.position.y = _names[chosen - 1].position.y
	_choice.prompt = "Chalk up the %s day" % MobyChaseBoat.DAYS[chosen % 3 + 1]


## A sperm whale in a few strokes, 12 cm long.
static func _chalk_whale() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(-0.060, 0.016), Vector2(-0.052, 0.022), Vector2(-0.020, 0.021), Vector2(0.004, 0.026), Vector2(0.020, 0.016),
			Vector2(0.044, 0.006), Vector2(0.062, 0.018), Vector2(0.066, 0.016), Vector2(0.056, 0.002), Vector2(0.066, -0.008), Vector2(0.060, -0.010), Vector2(0.043, -0.002),
			Vector2(0.010, -0.015), Vector2(-0.018, -0.018), Vector2(-0.034, -0.012), Vector2(-0.052, -0.014), Vector2(-0.054, -0.010), Vector2(-0.040, -0.007), Vector2(-0.060, -0.004)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i: int in Geometry2D.triangulate_polygon(outline):
		tool.add_vertex(Vector3(outline[i].x, outline[i].y, 0))
	tool.set_material(_two_sided())
	return tool.commit()


static func _two_sided() -> StandardMaterial3D:
	var chalk := StandardMaterial3D.new()
	chalk.albedo_color = CHALK
	chalk.roughness = 0.95
	chalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	return chalk
