extends Prop
## The drinks cart: take a tumbler, add ice, pour, and drink it.

const BOTTLES: Array[Array] = [["ginger ale", "#d8b45a", "Flat, sweet, and cold."], ["rye", "#a85a1c", "It burns politely."], ["the good stuff", "#5a2410", "Older than the building. Smoother, too."], ["something teal", "#2f8f8a", "You remember a tune you never learned."]]
const ID := &"tv_tumbler"

var _tumblers: Array[Node3D] = []
var _taken := 0


func _ready() -> void:
	for i: int in BOTTLES.size():
		var at := Vector3(-0.36 + i * 0.16, 0.8, -0.1)
		lathe([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.05, 0.01), Vector2(0.05, 0.1), Vector2(0.018, 0.15), Vector2(0.016, 0.19), Vector2(0.021, 0.195), Vector2(0, 0.196)], at, String(BOTTLES[i][1]) + " r0.08 a0.8")
		ball(0.02, at + Vector3(0, 0.215, 0), "#cfe0e4 r0.05 a0.6")
		handle("Pour " + String(BOTTLES[i][0]), Vector3(0.13, 0.26, 0.13), at + Vector3(0, 0.12, 0), _pour.bind(i))
	for i: int in 4:
		var glass := pivot(Vector3(-0.3 + i * 0.1, 0.8, 0.12))
		_glass(glass)
		_tumblers.append(glass)
	handle("Take a glass", Vector3(0.44, 0.13, 0.12), Vector3(-0.15, 0.86, 0.12), _take)
	handle("Add ice", Vector3(0.2, 0.22, 0.2), Vector3(0.36, 0.9, 0.0), _ice)


func _glass(parent: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.037, 0.085), Vector2(0.034, 0.085), Vector2(0.031, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "#dfeaec r0.05 a0.35", parent)


func _take(player: Player) -> void:
	if Hands.has(self, ID):
		Captions.say(self, "One at a time.")
		return
	var held := Held.new(ID, "Tumbler", Vector3(0.08, 0.09, 0.08))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.3, -0.45))
	held.data = {"level": 0.0, "color": "", "ice": 0, "taste": ""}
	_glass(held)
	Hands.of(player).take(held)
	sound("ice_drop", Vector3(-0.15, 0.85, 0.1), -20.0, 1.6)
	_taken += 1
	for i: int in _tumblers.size():
		_tumblers[i].visible = i >= _taken % (_tumblers.size() + 1)


func _ice(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != ID:
		Captions.say(self, "Ice, still square. Take a glass first.")
		return
	if held.data.ice >= 3:
		return
	held.data.ice += 1
	var cube := rounded(Vector3.ONE * 0.024, 0.004, Vector3(-0.01 + 0.012 * held.data.ice, 0.02 + 0.018 * held.data.ice, 0.006 * (held.data.ice - 2)), "#e8f4f8 r0.05 a0.55", held)
	cube.rotation = Vector3(held.data.ice, held.data.ice * 2.0, 0.4)
	sound("ice_drop", Vector3(0.36, 0.9, 0), -10.0)


func _pour(player: Player, which: int) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != ID:
		Captions.say(self, "It wants a glass.")
		return
	held.data.level = 1.0
	held.data.color = BOTTLES[which][1]
	held.data.taste = BOTTLES[which][2]
	held.title = String(BOTTLES[which][0]).capitalize()
	held.verb = "Drink"
	held.on_use = func(by: Player) -> void: _drink(held, by)
	sound("tv_pour", Vector3(-0.1, 0.9, 0), -8.0)
	_fill(held)
	Hands.of(player).describe()


static func _fill(held: Held) -> void:
	var old := held.get_node_or_null(^"Drink")
	if old != null:
		held.remove_child(old)
		old.queue_free()
	if held.data.level <= 0.0:
		return
	var high: float = 0.055 * held.data.level
	var drink := Blocks.add_mesh(held, "Drink", Blocks.cylinder_mesh(Vector3(0.062, high, 0.062), String(held.data.color) + " r0.05 a0.85"), Vector3(0, 0.012 + high / 2.0, 0))
	drink.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


static func _drink(held: Held, by: Player) -> void:
	held.data.level = snappedf(held.data.level - 0.34, 0.01)
	Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -16.0, 0.8)
	if held.data.level > 0.7 or held.data.level <= 0.0:
		Captions.say(by, String(held.data.taste) if held.data.level > 0.0 else "Gone.")
	_fill(held)
	if held.data.level <= 0.0:
		held.title = "Tumbler"
		held.verb = ""
		held.on_use = Callable()
		Hands.of(by).describe()
