extends Prop
## Climbing harnesses on pegs, and a coil of rope below. The player can wear one.

const PAINTS: Array[String] = ["#7fb9e0 r0.8", "#e4572e r0.8", "#1c2b4a r0.8", "#f2b632 r0.8"]

static var wearing := -1

var _hung: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _coil: Node3D


func _ready() -> void:
	wearing = -1
	for i: int in 4:
		var node := pivot(Vector3(-0.54 + i * 0.36, 1.62, 0.1))
		_harness(node, PAINTS[i])
		_hung.append(node)
		_handles.append(handle("Put on a harness", Vector3(0.3, 0.7, 0.2), node.position + Vector3(0, -0.3, 0), func(player: Player) -> void: _wear(player, i)))
	_coil = pivot(Vector3(0.36, 0.0, 0.16))
	_coil.add_child(_make_coil())
	handle("Take the rope", Vector3(0.44, 0.34, 0.42), Vector3(0.36, 0.17, 0.18), _take_coil)


func _harness(node: Node3D, paint: String) -> void:
	var belt: Array[Vector3] = []
	for i: int in 19:
		var turned := TAU * i / 18.0
		belt.append(Vector3(sin(turned) * 0.13, -0.08 - 0.05 * cos(turned), cos(turned) * 0.05))
	for y: float in [0.0, -0.024, -0.048]: # Webbing, three rows wide.
		tube(belt, 0.013, paint, node).position.y = y
	for side: float in [-1.0, 1.0]:
		var leg: Array[Vector3] = []
		for i: int in 15:
			var turned := TAU * i / 14.0
			leg.append(Vector3(side * 0.075 + sin(turned) * 0.068, -0.44 - 0.07 * cos(turned), 0.01 + cos(turned) * 0.03))
		for y: float in [0.0, -0.022]:
			tube(leg, 0.012, paint, node).position.y = y
		tube([Vector3(side * 0.06, -0.15, 0.05), Vector3(side * 0.03, -0.28, 0.055), Vector3(side * 0.05, -0.38, 0.03)], 0.007, "#f1ece0 r0.8", node)
	tube([Vector3(0, 0.0, 0.0), Vector3(0, -0.05, -0.03)], 0.006, "#f1ece0 r0.8", node)
	var gate: Array[Vector3] = []
	for i: int in 13:
		gate.append(Vector3(cos(TAU * i / 12.0) * 0.02, -0.21 + sin(TAU * i / 12.0) * 0.038, 0.06))
	tube(gate, 0.0045, "chrome", node)


func _wear(player: Player, which: int) -> void:
	if wearing == which:
		wearing = -1
		sound("gym_hall_clip", _hung[which].position, -6.0, 0.85)
	else:
		wearing = which
		sound("gym_hall_clip", _hung[which].position, -4.0)
		player.hint_changed.emit("It has already been let out to your size")
		fact("gym_harness")
	for i: int in 4:
		_hung[i].visible = i != wearing
		_handles[i].prompt = "Hang up the harness" if i == wearing else "Put on a harness"


static func _make_coil() -> Node3D:
	var root := Node3D.new()
	var path := PackedVector3Array()
	for i: int in 170:
		var turned := TAU * i / 17.0
		var wide := 0.15 + 0.018 * sin(i * 1.3)
		path.append(Vector3(cos(turned) * wide, 0.02 + 0.13 * float(i) / 170.0 + 0.012 * sin(i * 0.7), sin(turned) * wide))
	var node := MeshInstance3D.new()
	node.mesh = Shapes.tube(path, 0.0105, Blocks.material("#e4572e r0.85"), 6)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return root


func _take_coil(player: Player) -> void:
	var hands := Hands.of(player)
	if _coil.visible:
		var held := Held.new(&"rope_coil", "Coil of rope", Vector3(0.34, 0.17, 0.34))
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.24, -0.42, -0.55))
		held.mass = 2.5
		held.add_child(_make_coil())
		hands.take(held)
		_coil.hide()
		sound("gym_hall_rope_hand", _coil.position, -6.0)
	elif hands.item != null and hands.item.id == &"rope_coil":
		hands.discard()
		_coil.show()
		sound("gym_hall_mat", _coil.position, -14.0, 1.4)
