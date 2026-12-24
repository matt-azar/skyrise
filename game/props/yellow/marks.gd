class_name YellowMarks
extends Node3D
## Strips of masking tape on the walls and the carpet: the player's, and a few others.
## Tape on a wall that moves goes with it. In the corridor each strip is on every turn.

const LONG := Vector3(0.21, 0.0012, 0.026)
const MOST := 60
const OTHERS_AFTER := 3 # Marks of the player's own before any others turn up.

## Each is {"at", "out", "turn", "on" (a panel or ""), "found"}, in metres from `on`.
var strips: Array[Dictionary] = []

var _nodes: Array[Node3D] = []
var _until := 30.0


## Sticks one strip on. `out` points away from the surface.
func stick(point: Vector3, out: Vector3, turn: float, on: Node = null, found := false) -> void:
	var yellow := get_parent() as Yellow
	var id := ""
	var home: Node3D = self
	for panel: String in yellow.shift.stands.keys() + yellow.shift.rests.keys():
		if yellow.shift.body_of(panel) == on:
			id = panel
			home = yellow.shift.body_of(panel)
	var at := home.to_local(point)
	var away := home.global_basis.inverse() * out
	strips.append({"at": [at.x, at.y, at.z], "out": [away.x, away.y, away.z], "turn": turn, "on": id, "found": found})
	_draw()


func peel(index: int) -> void:
	strips.remove_at(index)
	Sounds.play(self, "yellow_tape_peel", Vector3.ZERO, -12.0)
	_draw()


func own() -> int:
	return strips.reduce(func(sum: int, strip: Dictionary) -> int: return sum + (0 if strip.found else 1), 0)


func capture() -> Array:
	return strips


func restore(saved: Array) -> void:
	strips.assign(saved)
	_draw()


func _process(delta: float) -> void:
	_until -= delta
	if _until > 0.0:
		return
	_until = randf_range(18.0, 34.0)
	leave_one()


## Leaves a mark somewhere the player has not been, if they are leaving their own.
func leave_one() -> bool:
	var yellow := get_parent() as Yellow
	if own() < OTHERS_AFTER:
		return false
	for spot: Array in Yellow.plan().found_marks:
		var at := Vector3(spot[0], spot[1], spot[2])
		var known := strips.any(func(strip: Dictionary) -> bool:
			return strip.found and Vector3(strip.at[0], strip.at[1], strip.at[2]).distance_to(at) < 0.4)
		if known or yellow.visited.has(Yellow.region_at(at)) and Yellow.region_at(at) != 0 or yellow.is_seen(to_global(at)) \
				or yellow.walker_at().distance_to(Vector2(at.x, at.z)) < 8.0:
			continue
		var out := Vector3(spot[3], 0, spot[4])
		for strip: Array in spot[5]: # Across, up and turn of each strip.
			stick(to_global(at + out.cross(Vector3.UP) * -float(strip[0]) + Vector3.UP * float(strip[1])), out, float(strip[2]), null, true)
		return true
	return false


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
