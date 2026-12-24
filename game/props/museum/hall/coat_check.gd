extends Prop
## Numbered hooks. A coat can go on any free one, and tags match coats.

const HOOKS := 8
const COATS: Array[Array] = [["Raincoat", "#8c7a50 r0.85"], ["Wool overcoat", "#2b3038 r0.95"], ["Child's coat", "#7a2f2a r0.95"]]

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
	rounded(Vector3(0.42, 0.1, 0.3), 0.045, Vector3(0, 0.05, 0), COATS[kind][1], coat)
	rounded(Vector3(0.36, 0.05, 0.24), 0.024, Vector3(0.02, 0.115, 0), COATS[kind][1], coat)
	coat.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.25, 0)), Vector3(0.2, -0.4, -0.55))
	coat.verb = "Check pockets"
	coat.on_use = func(by: Player) -> void:
		Captions.say(by, ["A ticket stub for a film that hasn't opened yet.", "A room key. No number.", "One mitten, right hand."][kind])
	return coat


func _make_coat(kind: int, parent: Node3D, top: float) -> void:
	var small := 0.72 if kind == 2 else 1.0
	var cloth: String = COATS[kind][1]
	var body: Array[Vector2] = [Vector2(0.15, -1.02), Vector2(0.155, -1.0), Vector2(0.125, -0.6), Vector2(0.12, -0.3), Vector2(0.125, -0.16), Vector2(0.07, -0.06), Vector2(0.03, -0.02), Vector2(0, -0.01)]
	var trunk := lathe(body, Vector3(0, top, 0.115), cloth, parent)
	trunk.scale = Vector3(1.05, 1, 0.55) * small
	for side: float in [-1.0, 1.0]:
		var sleeve := lathe([Vector2(0.042, -0.68), Vector2(0.044, -0.66), Vector2(0.05, -0.3), Vector2(0.046, -0.08), Vector2(0, -0.02)], Vector3(side * 0.085 * small, top - 0.06 * small, 0.13), cloth, parent)
		sleeve.rotation.z = side * 0.07
		sleeve.scale = Vector3.ONE * small
		var lapel := rounded(Vector3(0.05, 0.26, 0.012), 0.005, Vector3(side * 0.024, top - 0.2 * small, 0.176), cloth, parent)
		lapel.rotation.z = side * -0.14
		lapel.scale = Vector3.ONE * small
	for i: int in 4:
		ball(0.009, Vector3(0.012, top - (0.36 + i * 0.13) * small, 0.115 + 0.069 * small), "#1b1712 r0.3", parent)


func _x(i: int) -> float:
	return (i - (HOOKS - 1) / 2.0) * 0.33
