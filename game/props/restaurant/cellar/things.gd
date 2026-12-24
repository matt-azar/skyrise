class_name RestCellarThings
## Bottles, glasses and tables of words that the cellar's props share.

const DATA := "res://data/restaurant/cellar.json"
const TALL := 0.3 ## To the lip of a wine bottle.
const GLASS := "#20331f r0.12"
const WAX := "#efe3c4 r0.6"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


static func by_id(list: String, id: String) -> Dictionary:
	for entry: Dictionary in data()[list]:
		if entry.id == id:
			return entry
	return {}


static func turned(parent: Node3D, outline: Array[Vector2], paint: String, at := Vector3.ZERO, sides := 18) -> MeshInstance3D:
	return meshed(parent, Shapes.lathe(PackedVector2Array(outline), Blocks.material(paint), sides), at)


static func meshed(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## A bottle standing on the parent's origin, 0.3 m to the lip.
static func bottle(parent: Node3D, glass := GLASS, paper := "#e4d8bb r0.85", wax := "#5a1c22 r0.5") -> void:
	turned(parent, [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.008), Vector2(0.038, 0.19), Vector2(0.032, 0.215), Vector2(0.016, 0.236), Vector2(0.0145, 0.29), Vector2(0, 0.29)], glass)
	if not wax.is_empty():
		turned(parent, [Vector2(0.0165, 0.245), Vector2(0.0155, 0.288), Vector2(0.017, 0.29), Vector2(0.0165, TALL), Vector2(0, TALL)], wax)
	if not paper.is_empty():
		turned(parent, [Vector2(0.0384, 0.06), Vector2(0.0384, 0.15)], paper)


## One of the family, to carry about and read.
static func family_bottle(which: int) -> Held:
	var family: Array = data().family
	var line: String = family[posmod(which, family.size())]
	var held := Held.new(&"wine_bottle", "Dusty bottle", Vector3(0.08, TALL, 0.08))
	bottle(held, ["#20331f r0.35", "#2f2414 r0.35", "#33402a r0.4"][posmod(which, 3)], ["#d9ceb0 r0.95", "#c9b98e r0.95", "#e4dcc6 r0.95"][posmod(which, 3)], ["#5a1c22 r0.6", "#1f4a4c r0.6", "#2a2624 r0.6"][posmod(which / 3, 3)])
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.3, -0.12)), Vector3(0.2, -0.36, -0.5))
	held.verb = "Read the label"
	held.on_use = func(_by: Player) -> void: Captions.say(held, line)
	held.data = {"family": which}
	return held


## A glass of something to drink in a few sips. `line` is said at the first.
static func served(kind: String, title: String, color: Color, line: String) -> Held:
	var held := Held.new(&"glass", title, Vector3(0.08, 0.18, 0.08))
	var glass := RestCellarGlass.new(kind)
	held.add_child(glass)
	glass.fill(0.6 if kind == "flute" else 0.38, color, 0.006 if kind == "flute" else 0.0)
	held.verb = "Drink"
	held.data = {"left": 3}
	held.on_use = func(by: Player) -> void:
		var left := int(held.data.left) - 1
		if left < 0:
			return
		held.data["left"] = left
		Sounds.play(held, "penthouse_sip", Vector3.ZERO, -8.0)
		glass.fill(glass.level * left / (left + 1.0), color)
		Captions.say(held, line if left == 2 else "It keeps its promises." if left == 1 else "The last of it. To absent guests.")
		if left == 0:
			held.title = "Empty glass"
			held.verb = ""
			Hands.of(by).describe()
	return held
