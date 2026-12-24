extends PenthouseKitchenProp
## Doors and drawers for a cabinet whose still parts come from data. Each bay
## opens, and most have something in them.
##
## Bays go from left to right, parted by "|". Each is a kind and what it holds:
##   l:pots      a door hinged on its left      r:pots    one hinged on its right
##   gl: gr:     the same with a glass panel    -         nothing
##   d:a,b,c     drawers from top to bottom

@export var bays := "l:pots|r:pots"
@export var width := 0.6
@export var bottom := 0.1
@export var height := 0.78
@export var depth := 0.6
## Where the fronts stand, from the prop's origin.
@export var front := 0.31
@export var shelf := 0.48
@export var finish := "#1c3a32 r0.32"

var _open: Array[bool] = []
var _parts: Array[Dictionary] = []


func _ready() -> void:
	remember()
	var list := bays.split("|")
	for i: int in list.size():
		var x := (i - (list.size() - 1) / 2.0) * width
		var kind := list[i].get_slice(":", 0)
		var holds := list[i].get_slice(":", 1).split(",")
		if kind == "-":
			continue
		if kind == "d":
			var tall := height / holds.size()
			for j: int in holds.size():
				_add_drawer(x, bottom + height - tall * (j + 0.5), tall, holds[j])
		else:
			_add_door(x, kind.ends_with("r"), kind.begins_with("g"), holds[0])


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	var was: Array = state
	for i: int in mini(was.size(), _parts.size()):
		if bool(was[i]) != _open[i]:
			_move(i, true)


func _add_door(x: float, right: bool, glazed: bool, holds: String) -> void:
	var side := 1.0 if right else -1.0
	var size := Vector3(width - 0.008, height - 0.008, 0.022)
	var hinge := pivot(Vector3(x + side * size.x / 2.0, bottom + height / 2.0, front))
	var key := "front %s %s %s" % [size, finish, glazed]
	var mesh := PenthouseLarder.cached(key, _glass_front.bind(size) if glazed else _front.bind(size))
	show_mesh(mesh, Vector3(-side * size.x / 2.0, 0, 0.011), hinge)
	var pull := PenthouseLarder.cached("pull", _pull)
	var knob := show_mesh(pull, Vector3(-side * (size.x - 0.045), 0.0 if glazed else size.y * 0.24, 0.022), hinge)
	knob.rotation.z = PI / 2.0
	_finish_part({"kind": "door", "node": hinge, "turn": side * 1.9, "holds": holds, "x": x, "y": bottom, "tall": height, "name": "cupboard"},
			Interactable.new(), size + Vector3(0, 0, 0.03), Vector3(-side * size.x / 2.0, 0, 0.02))
	if glazed: # What is behind glass shows from the start.
		_parts[-1]["filled"] = true
		_fill(_parts[-1])


func _add_drawer(x: float, y: float, tall: float, holds: String) -> void:
	var size := Vector3(width - 0.008, tall - 0.008, 0.022)
	var slide := pivot(Vector3(x, y, front))
	show_mesh(PenthouseLarder.cached("front %s %s drawer" % [size, finish], _front.bind(size)), Vector3(0, 0, 0.011), slide)
	show_mesh(PenthouseLarder.cached("pull", _pull), Vector3(0, 0.0, 0.022), slide)
	_finish_part({"kind": "drawer", "node": slide, "holds": holds, "x": x, "y": y, "tall": tall, "name": "drawer"},
			Interactable.new(), size + Vector3(0, 0, 0.03), Vector3(0, 0, 0.02))


func _finish_part(entry: Dictionary, grip: Interactable, size: Vector3, at: Vector3) -> void:
	var index := _parts.size()
	grip.position = at
	(entry.node as Node3D).add_child(grip)
	Blocks.add_shape(grip, "Shape", size, Vector3.ZERO)
	grip.used.connect(func(_player: Player) -> void: _move(index))
	grip.prompt = "Open the " + String(entry.name)
	entry["grip"] = grip
	_parts.append(entry)
	_open.append(false)


func _move(index: int, instant := false) -> void:
	var entry := _parts[index]
	var now := not _open[index]
	_open[index] = now
	(entry.grip as Interactable).prompt = ("Close the " if now else "Open the ") + String(entry.name)
	if now and not entry.has("filled"):
		entry["filled"] = true
		_fill(entry)
	var node := entry.node as Node3D
	var way := "rotation:y" if entry.kind == "door" else "position:z"
	var to := (float(entry.turn) if now else 0.0) if entry.kind == "door" else front + (depth * 0.62 if now else 0.0)
	if instant:
		node.set_indexed(NodePath(way), to)
		return
	if entry.kind == "door":
		sound("door_open" if now else "door_close", node.position, -16.0, randf_range(1.35, 1.5))
	else:
		sound("penthouse_kitchen_drawer", node.position, -12.0, 1.0 if now else 1.12)
	create_tween().tween_property(node, way, to, 0.45).set_trans(Tween.TRANS_SINE)


## Puts things in on first opening, so closed cupboards cost nothing.
func _fill(entry: Dictionary) -> void:
	if entry.kind == "door":
		var inside := pivot(Vector3(entry.x, bottom + 0.002, front - depth / 2.0))
		PenthouseStores.cupboard(self, inside, entry.holds, width, shelf - bottom)
		return
	var slide := entry.node as Node3D
	var size := Vector3(width - 0.05, float(entry.tall) * 0.7, depth * 0.72)
	var wood := "#4a3020 r0.7"
	var key := "drawer %s" % size
	show_mesh(PenthouseLarder.cached(key, func() -> Mesh:
		var parts: Array = [[Blocks.box_mesh(Vector3(size.x, 0.008, size.z), "#20372f r0.95"), Vector3(0, 0, 0)]]
		for side: float in [-1.0, 1.0]:
			parts.append([Blocks.box_mesh(Vector3(0.012, size.y, size.z), wood), Vector3(side * size.x / 2.0, size.y / 2.0, 0)])
		parts.append([Blocks.box_mesh(Vector3(size.x, size.y, 0.012), wood), Vector3(0, size.y / 2.0, -size.z / 2.0)])
		return PenthouseLarder.gather(parts)), Vector3(0, -float(entry.tall) * 0.42, -size.z / 2.0), slide)
	PenthouseStores.drawer(self, pivot(Vector3(0, -float(entry.tall) * 0.42 + 0.005, -size.z / 2.0), slide), entry.holds)


## A slab with a raised middle, set off by thin brass lines.
func _front(size: Vector3) -> Mesh:
	var parts: Array = [[PenthouseLarder.slab(size, 0.004, finish), Vector3.ZERO]]
	var inner := Vector3(size.x - 0.07, size.y - minf(0.07, size.y * 0.4), 0.008)
	parts.append([PenthouseLarder.slab(inner, 0.003, finish), Vector3(0, 0, size.z / 2.0 + 0.002)])
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.box_mesh(Vector3(0.0035, inner.y, 0.003), "pent_brass"), Vector3(side * (inner.x / 2.0 + 0.009), 0, size.z / 2.0)])
	return PenthouseLarder.gather(parts)


func _glass_front(size: Vector3) -> Mesh:
	var parts: Array = [[Blocks.box_mesh(Vector3(size.x - 0.08, size.y - 0.08, 0.004), "glass"), Vector3.ZERO]]
	for side: float in [-1.0, 1.0]:
		parts.append([PenthouseLarder.slab(Vector3(0.045, size.y, size.z), 0.004, finish), Vector3(side * (size.x - 0.045) / 2.0, 0, 0)])
		parts.append([PenthouseLarder.slab(Vector3(size.x - 0.09, 0.045, size.z), 0.004, finish), Vector3(0, side * (size.y - 0.045) / 2.0, 0)])
		parts.append([Blocks.box_mesh(Vector3(0.006, size.y - 0.09, 0.01), "pent_brass"), Vector3(side * size.x * 0.15, 0, 0)])
	parts.append([Blocks.box_mesh(Vector3(size.x - 0.09, 0.006, 0.01), "pent_brass"), Vector3(0, size.y * 0.24, 0)])
	return PenthouseLarder.gather(parts)


## A stepped brass handle.
static func _pull() -> Mesh:
	return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.12, 0.022, 0.008), 0.003, "pent_brass"), Vector3(0, 0, 0.004)],
		[PenthouseLarder.slab(Vector3(0.09, 0.016, 0.014), 0.004, "pent_brass"), Vector3(0, 0, 0.012)],
		[PenthouseLarder.slab(Vector3(0.055, 0.011, 0.012), 0.004, "pent_brass"), Vector3(0, 0, 0.022)]])
