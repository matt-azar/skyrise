class_name BowlingTools
extends Prop
## Walt's tool board. Every tool has its painted outline. One outline is empty,
## and stays that way for longer than a day only if you stay.

const STEEL := "#a4a8ac r0.3 m0.9"
const GRIP := "#d4622a r0.4"
const MISSING := "wrench_7_16"
## Name, what the player is told it is, and where it hangs.
const PLACES: Array[Array] = [
	["hammer", "Hammer", Vector3(-0.6, 0.62, 0.03)],
	["mallet", "Mallet", Vector3(-0.41, 0.62, 0.03)],
	["driver_large", "Screwdriver", Vector3(-0.25, 0.64, 0.03)],
	["driver_small", "Screwdriver", Vector3(-0.15, 0.66, 0.03)],
	["pliers", "Pliers", Vector3(-0.02, 0.64, 0.03)],
	["wrench_9_16", "9/16 wrench", Vector3(0.16, 0.62, 0.03)],
	["wrench_1_2", "1/2 wrench", Vector3(0.27, 0.635, 0.03)],
	[MISSING, "7/16 wrench", Vector3(0.37, 0.65, 0.03)],
	["wrench_3_8", "3/8 wrench", Vector3(0.46, 0.665, 0.03)],
	["brush", "Pin brush", Vector3(0.61, 0.62, 0.03)],
	["saw", "Saw", Vector3(-0.36, 0.25, 0.03)],
]

var _hung: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	var board := BowlingAssembly.new()
	for place: Array in PLACES:
		var id := String(place[0])
		var at := place[2] as Vector3
		var mesh := make(id)
		board.shadow(mesh, Vector3(at.x, at.y, 0.0212), "#efe2c6 r0.8", Vector2(1.05, 1.12) if id == "saw" else Vector2(1.14, 1.05))
		var tool_node := pivot(at)
		part(mesh, Vector3.ZERO, tool_node)
		_hung[id] = tool_node
		var space := mesh.get_aabb()
		var reach := handle("", space.size.max(Vector3(0.08, 0.1, 0.05)), at + space.get_center(), _use.bind(id, String(place[1])))
		_handles[id] = reach
		board.cylinder(0.003, 0.03, Vector3(at.x, at.y + space.end.y - 0.004, 0.035), "chrome", Vector3(90, 0, 0), 8)
		_label(id)
	for y: int in 11: # Holes in the pegboard
		for x: int in 16:
			board.cylinder(0.0032, 0.0006, Vector3(-0.7 + x * 0.0933, 0.045 + y * 0.095, 0.0202), "#5a4024 r1", Vector3(90, 0, 0), 6)
	board.text("7/16", 0.045, Vector3(0.37, 0.47, 0.0215), "#7a2a22 r0.8", "typed")
	board.text("PUT IT BACK", 0.075, Vector3(0.0, 0.93, 0.0215), "#1d6b6e r0.7", "bold")
	part(board.build(), Vector3.ZERO)
	_hung[MISSING].hide()
	_label(MISSING)
	var log_ := Document.new()
	log_.text = "bowling/maintenance"
	log_.lying = false
	add_child(log_)
	log_.position = Vector3(0.36, 0.215, 0.034)
	var clip := BowlingAssembly.new()
	clip.rounded(Vector3(0.235, 0.32, 0.006), 0.002, Vector3(0.36, 0.225, 0.026), "#6e4a2c r0.6")
	clip.rounded(Vector3(0.09, 0.025, 0.014), 0.004, Vector3(0.36, 0.366, 0.036), "chrome")
	part(clip.build(), Vector3.ZERO)


## A tool at the origin, hanging down and facing +Z.
static func make(id: String) -> Mesh:
	var made := BowlingAssembly.new()
	match id.get_slice("_", 0):
		"hammer":
			made.rounded(Vector3(0.026, 0.27, 0.018), 0.008, Vector3(0, -0.02, 0), "maple")
			made.rounded(Vector3(0.05, 0.03, 0.03), 0.006, Vector3(0.0, 0.125, 0), STEEL)
			made.cylinder(0.016, 0.03, Vector3(0.036, 0.125, 0), STEEL, Vector3(0, 0, 90))
			made.prism(PackedVector2Array([Vector2(-0.02, 0.012), Vector2(-0.05, 0.004), Vector2(-0.066, -0.014), Vector2(-0.05, -0.006), Vector2(-0.02, -0.01)]), 0.022, Vector3(0, 0.125, 0), STEEL)
		"mallet":
			made.rounded(Vector3(0.026, 0.27, 0.02), 0.008, Vector3(0, -0.02, 0), "maple")
			made.cylinder(0.034, 0.11, Vector3(0, 0.12, 0), "#23211f r0.8", Vector3(0, 0, 90))
			for side: float in [-1.0, 1.0]:
				made.cylinder(0.035, 0.008, Vector3(side * 0.045, 0.12, 0), GRIP, Vector3(0, 0, 90))
		"driver":
			var k := 1.0 if id.ends_with("large") else 0.78
			made.lathe([Vector2(0, 0), Vector2(0.009, 0), Vector2(0.016, 0.012), Vector2(0.017, 0.07), Vector2(0.011, 0.088), Vector2(0.013, 0.096), Vector2(0, 0.098)], Vector3(0, 0.03 * k, 0), "#1d6b6e r0.3" if k == 1.0 else "#d9a030 r0.3", Vector3.ZERO, 8)
			made.cylinder(0.0045, 0.17 * k, Vector3(0, 0.03 * k - 0.085 * k, 0), STEEL)
			made.box(Vector3(0.011, 0.014, 0.0025), Vector3(0, 0.03 * k - 0.175 * k, 0), STEEL)
		"pliers":
			for side: float in [-1.0, 1.0]:
				made.prism(PackedVector2Array([Vector2(0, 0.0), Vector2(side * 0.016, 0.02), Vector2(side * 0.013, 0.05), Vector2(side * 0.004, 0.075), Vector2(0, 0.075), Vector2(-side * 0.004, 0.01)]), 0.012, Vector3(0, 0.03, 0), STEEL)
				made.tube([Vector3(-side * 0.004, 0.03, 0), Vector3(side * 0.018, 0.0, 0), Vector3(side * 0.024, -0.05, 0), Vector3(side * 0.016, -0.11, 0)], 0.0075, "#5c1a1c r0.5", 7)
			made.cylinder(0.01, 0.018, Vector3(0, 0.035, 0), STEEL, Vector3(90, 0, 0), 12)
		"wrench":
			var k: float = {"wrench_9_16": 1.0, "wrench_1_2": 0.9, "wrench_7_16": 0.8, "wrench_3_8": 0.7}[id]
			made.rounded(Vector3(0.017 * k, 0.2 * k, 0.007), 0.003, Vector3(0, 0, 0), STEEL)
			made.prism(PackedVector2Array([Vector2(-0.01, 0), Vector2(0.01, 0), Vector2(0.025, 0.02), Vector2(0.022, 0.045), Vector2(0.012, 0.052), Vector2(0.01, 0.026), Vector2(-0.01, 0.026), Vector2(-0.012, 0.052), Vector2(-0.022, 0.045), Vector2(-0.025, 0.02)].map(func(point: Vector2) -> Vector2: return point * k)), 0.009, Vector3(0, 0.09 * k, 0), STEEL)
			made.lathe([Vector2(0.01 * k, -0.0045), Vector2(0.02 * k, -0.0045), Vector2(0.02 * k, 0.0045), Vector2(0.01 * k, 0.0045), Vector2(0.01 * k, -0.0045)], Vector3(0, -0.112 * k, 0), STEEL, Vector3(90, 0, 0), 16)
		"brush":
			made.rounded(Vector3(0.022, 0.14, 0.016), 0.007, Vector3(0, 0.05, 0), "maple")
			made.rounded(Vector3(0.05, 0.16, 0.018), 0.008, Vector3(0, -0.09, 0), "maple")
			made.box(Vector3(0.042, 0.15, 0.022), Vector3(0, -0.09, 0.018), "#efe2c6 r1")
		"saw":
			made.prism(PackedVector2Array([Vector2(-0.12, 0.05), Vector2(0.3, 0.01), Vector2(0.3, -0.03), Vector2(-0.12, -0.075)]), 0.0016, Vector3(-0.02, 0, 0), STEEL)
			for bar: Array in [[Vector3(-0.2, 0.0, 0), Vector3(0.026, 0.13, 0.02), 12.0], [Vector3(-0.15, 0.058, 0), Vector3(0.1, 0.024, 0.02), -6.0], [Vector3(-0.155, -0.064, 0), Vector3(0.1, 0.024, 0.02), 4.0], [Vector3(-0.125, 0, 0), Vector3(0.03, 0.125, 0.018), 0.0]]:
				made.rounded(bar[1], 0.009, bar[0], "bowling_walnut", Vector3(0, 0, bar[2]))
	return made.build()


static func held(id: String, title: String) -> Held:
	var tool_mesh := make(id)
	var space := tool_mesh.get_aabb()
	var item := Held.new(StringName("bowling_tool:" + id), title, Vector3(maxf(space.size.x, 0.03), 0.02, space.size.y))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.25, 0)), Vector3(0.18, -0.2, -0.42))
	item.mass = 0.5
	var node := MeshInstance3D.new()
	node.mesh = tool_mesh
	node.rotation.x = -PI / 2.0
	node.position = Vector3(0, 0.008, 0)
	item.add_child(node)
	return item


func _label(id: String) -> void:
	var title := ""
	for place: Array in PLACES:
		if place[0] == id:
			title = String(place[1]).to_lower()
	_handles[id].prompt = "Take the " + title if _hung[id].visible else "7/16. It should be here" if id == MISSING else "Hang up the " + title


func _use(player: Player, id: String, title: String) -> void:
	if _hung[id].visible:
		_hung[id].hide()
		sound("bowling_tool", _hung[id].position, -10.0)
		Hands.of(player).take(held(id, title))
	elif Hands.has(self, "bowling_tool:" + id):
		Hands.of(player).discard()
		_hung[id].show()
		sound("bowling_tool", _hung[id].position, -8.0, 0.9)
		if id == MISSING:
			Captions.say(self, "It fits its outline. It will be gone again by Tuesday.")
	elif id == MISSING:
		Captions.say(self, "Somebody has worn the paint away, checking.")
	_label(id)
