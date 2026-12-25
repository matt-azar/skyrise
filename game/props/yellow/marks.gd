class_name YellowMarks
extends Node3D
## Strips of masking tape that the player has stuck on the walls and the carpet.
## Tape on a wall that moves goes with it. In the corridor each strip is on every turn.

const LONG := Vector3(0.21, 0.0012, 0.026)
const MOST := 60

## Each is {"at", "out", "turn", "on" (a panel or "")}, in metres from `on`.
var strips: Array[Dictionary] = []

var _nodes: Array[Node3D] = []


## Sticks one strip on. `out` points away from the surface.
func stick(point: Vector3, out: Vector3, turn: float, on: Node = null) -> void:
	var yellow := get_parent() as Yellow
	var id := ""
	var home: Node3D = self
	for panel: String in yellow.shift.stands.keys() + yellow.shift.rests.keys():
		if yellow.shift.body_of(panel) == on:
			id = panel
			home = yellow.shift.body_of(panel)
	var at := home.to_local(point)
	var away := home.global_basis.inverse() * out
	strips.append({"at": [at.x, at.y, at.z], "out": [away.x, away.y, away.z], "turn": turn, "on": id})
	_draw()


func peel(index: int) -> void:
	strips.remove_at(index)
	Sounds.play(self, "yellow_tape_peel", Vector3.ZERO, -12.0)
	_draw()


func own() -> int:
	return strips.size()


func capture() -> Array:
	return strips


func restore(saved: Array) -> void:
	strips.assign(saved)
	_draw()


func _draw() -> void:
	for node: Node3D in _nodes:
		node.queue_free()
	_nodes.clear()
	var yellow := get_parent() as Yellow
	for i: int in strips.size():
		var strip := strips[i]
		var home: Node3D = self if String(strip.on).is_empty() else yellow.shift.body_of(strip.on)
		var at := Vector3(strip.at[0], strip.at[1], strip.at[2])
		var copies: Array[float] = [0.0]
		if home == self and Yellow.LOOP.has_point(Vector2(at.x, at.z)):
			at.x = fposmod(at.x + 12.0, 6.0) - 12.0
			copies = [0.0, 6.0, 12.0, 18.0]
		for east: float in copies:
			_nodes.append(_strip(home, at + Vector3.RIGHT * east, Vector3(strip.out[0], strip.out[1], strip.out[2]), strip.turn, i))
	yellow.light.tell_materials()


func _strip(home: Node3D, at: Vector3, out: Vector3, turn: float, index: int) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = Blocks.box_mesh(LONG, "yellow_paper")
	var up := out.normalized()
	var side := Vector3.UP.cross(up).normalized() if absf(up.y) < 0.9 else Vector3.RIGHT
	node.transform = Transform3D(Basis(side, up, side.cross(up)) * Basis(Vector3.UP, turn), at + up * 0.001)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	home.add_child(node)
	var handle := Interactable.new()
	handle.prompt = "Peel off the tape"
	node.add_child(handle)
	Blocks.add_shape(handle, "Shape", Vector3(LONG.x, 0.02, 0.06), Vector3.ZERO)
	handle.used.connect(func(_by: Player) -> void: peel(index))
	return node
