extends Prop
## Numbered hooks. A coat can go on any free one, and tags match coats.

const HOOKS := 8
## The name, the model from tools/assets/hung_coats.py and its color when folded.
const COATS: Array[Array] = [["Raincoat", "raincoat", "c8b27c"], ["Wool overcoat", "overcoat", "4a515c"], ["Child's coat", "child_coat", "b04a42"]]

## What hangs on each hook: an index into COATS, or -1.
var hung: Array = [-1, 1, -1, -1, 0, -1, 2, -1]

var _things: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in HOOKS:
		var x := _x(i)
		tube([Vector3(x, 1.63, 0.03), Vector3(x, 1.6, 0.09), Vector3(x, 1.635, 0.11)], 0.007, "museum_brass")
		cylinder(0.022, 0.006, Vector3(x, 1.73, 0.034), "museum_brass").rotation.x = PI / 2.0
		words(str(i + 1), 0.03, Vector3(x, 1.73, 0.039), Color("2a1c12"), "serif_bold")
		var holder := pivot(Vector3(x, 0, 0))
		_things.append(holder)
		_handles.append(handle("", Vector3(0.3, 1.0, 0.24), Vector3(x, 1.3, 0.12), _swap.bind(i)))
	_show()


func capture() -> Variant:
	return hung


func restore(state: Variant) -> void:
	hung = (state as Array).map(func(value: Variant) -> int: return int(value))
	_show()


func _process(_delta: float) -> void:
	var carrying := Hands.has(self, "museum_coat")
	for i: int in HOOKS:
		_handles[i].enabled = carrying != (int(hung[i]) >= 0)
		_handles[i].prompt = "Hang coat on %d" % (i + 1) if carrying else "Take coat from %d" % (i + 1)


func _swap(player: Player, i: int) -> void:
	if int(hung[i]) >= 0:
		Hands.of(player).take(_make_held(int(hung[i])))
		hung[i] = -1
	elif Hands.has(self, "museum_coat"):
		hung[i] = int(Hands.carried(self).data.coat)
		Hands.of(player).discard()
	sound("museum_cloth", Vector3(_x(i), 1.4, 0.1), -8.0)
	_show()


func _show() -> void:
	for i: int in HOOKS:
		for old: Node in _things[i].get_children():
			old.queue_free()
		if int(hung[i]) >= 0:
			_make_coat(int(hung[i]), _things[i], 1.6)


func _make_held(kind: int) -> Held:
	var coat := Held.new(&"museum_coat", COATS[kind][0], Vector3(0.4, 0.12, 0.3))
	coat.data["coat"] = kind
	var places: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3.ONE * (0.8 if kind == 2 else 1.05)), Vector3.ZERO)]
	var tints: Array[Color] = [Color(String(COATS[kind][2]))]
	coat.add_child(Sculpted.crowd("hung_coats", "folded", places, tints))
	coat.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.25, 0)), Vector3(0.2, -0.4, -0.55))
	coat.verb = "Check pockets"
	coat.on_use = func(by: Player) -> void:
		Captions.say(by, ["A ticket stub from the Halcyon.", "A room key with a brass fob.", "One red mitten."][kind])
	return coat


func _make_coat(kind: int, parent: Node3D, top: float) -> void:
	var coat := part(Sculpted.mesh("hung_coats", String(COATS[kind][1])), Vector3(0, top, 0.11), parent)
	coat.scale = Vector3.ONE * (0.72 if kind == 2 else 1.0)


func _x(i: int) -> float:
	return (i - (HOOKS - 1) / 2.0) * 0.33
