class_name HauntedCoffin
extends Node3D
## A coffin or casket built from an entry of "caskets" in data/haunted_trade.json,
## with a lid that opens. It lies along Z with its head toward -Z, and the origin
## is under its middle.

const WALL := 0.022
const OPEN := 1.86 # Radians.

var model: Dictionary = {}
var long := 2.0
var deep := 0.36
## Where the lid hinges, for things fixed to it.
var lid: Node3D

var _body: Node3D
var _half := 0.33
var _amount := 0.0


static func create(id: String) -> HauntedCoffin:
	var made := HauntedCoffin.new()
	made.name = "Coffin"
	made.model = (HauntedService.data().caskets[id] as Dictionary).duplicate()
	made.build()
	return made


## Changes what it is made of. Takes any of "wood", "metal" and "lining".
func dress(changes: Dictionary) -> void:
	model.merge(changes, true)
	build()


## 0 is shut and 1 is wide open.
func open_to(amount: float) -> void:
	_amount = amount
	lid.rotation.z = amount * OPEN


func build() -> void:
	long = model.long
	deep = model.deep
	if _body == null:
		_body = Node3D.new()
		add_child(_body)
		lid = Node3D.new()
		add_child(lid)
	for node: Node in _body.get_children() + lid.get_children():
		if not node is Interactable:
			node.get_parent().remove_child(node)
			node.queue_free()
	var plan := _plan(0.0)
	_half = maxf(float(model.wide[1]), float(model.wide[0])) / 2.0
	var wood: String = model.wood
	_lay(_plan(0.018), 0.03, 0.015, wood, _body)
	_lay(_plan(0.03), 0.012, 0.006, model.metal if model.handles == "bar" else wood, _body)
	_walls(plan, deep - 0.03, 0.03, WALL, wood)
	_walls(_plan(0.012), 0.022, deep - 0.05, 0.02, wood)
	_walls(_plan(-WALL), deep - 0.045, 0.035, 0.014, model.lining)
	_lay(_plan(-WALL - 0.01), 0.05, 0.055, model.lining, _body)
	for i: int in 9: # Tufts.
		_add(HauntedShapes.sphere(Vector3(0.018, 0.008, 0.018), Blocks.material(model.metal), 8), Vector3((i % 3 - 1) * 0.12, 0.082, -0.1 + (i / 3) * 0.3), _body)
	if model.get("partition", false):
		_add(Blocks.box_mesh(Vector3(0.03, deep - 0.05, long - 0.06), wood), Vector3(0, 0.03 + (deep - 0.05) / 2.0, 0), _body)
		for way: float in [-1.0, 1.0]:
			_pillow(way * 0.27)
	else:
		_pillow(0.0)
	_handles(plan)
	if model.get("bell", false):
		_safety_bell()
	HauntedJoin.merge(_body)
	_make_lid()
	Blocks.light_from_probes(self)
	open_to(_amount)


func _pillow(x: float) -> void:
	var wide := minf(float(model.wide[0]) * 0.8, 0.4)
	_add(Blocks.rounded_mesh(Vector3(wide, 0.09, 0.24), 0.04, model.lining), Vector3(x, 0.115, -long / 2.0 + 0.2), _body)
	_add(Blocks.box_mesh(Vector3(wide + 0.05, 0.012, 0.29), model.lining), Vector3(x, 0.086, -long / 2.0 + 0.2), _body)


## Its outline from above, as (x, z), grown by some meters.
func _plan(grow: float) -> PackedVector2Array:
	var end := long / 2.0 + grow
	var head: float = float(model.wide[0]) / 2.0 + grow
	var foot: float = float(model.wide[2]) / 2.0 + grow
	if model.plan == "casket":
		return PackedVector2Array([Vector2(-head, -end), Vector2(head, -end), Vector2(foot, end), Vector2(-foot, end)])
	var shoulder: float = float(model.wide[1]) / 2.0 + grow
	var down := -long / 2.0 + long * 0.27
	return PackedVector2Array([Vector2(-head, -end), Vector2(head, -end), Vector2(shoulder, down), Vector2(foot, end), Vector2(-foot, end), Vector2(-shoulder, down)])


func _add(mesh: Mesh, at: Vector3, parent: Node3D, turn := Basis.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = Transform3D(turn, at)
	parent.add_child(node)
	return node


## An outline lying flat, its middle at height `y`.
func _lay(points: PackedVector2Array, thick: float, y: float, material: String, parent: Node3D, shift := Vector3.ZERO) -> void:
	var outline := PackedVector2Array()
	for point: Vector2 in points:
		outline.append(Vector2(point.x, -point.y))
	_add(HauntedShapes.prism(outline, thick, Blocks.material(material)), Vector3(0, y, 0) + shift, parent, Basis(Vector3.RIGHT, -PI / 2.0))


func _walls(points: PackedVector2Array, high: float, from: float, thick: float, material: String) -> void:
	for i: int in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var along := b - a
		_add(Blocks.box_mesh(Vector3(along.length() + thick * 0.6, high, thick), material), Vector3((a.x + b.x) / 2.0, from + high / 2.0, (a.y + b.y) / 2.0),
				_body, Basis(Vector3.UP, -atan2(along.y, along.x)))


func _handles(plan: PackedVector2Array) -> void:
	var metal: String = model.metal
	for way: float in [-1.0, 1.0]:
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		if model.plan == "casket":
			a = plan[1 if way > 0.0 else 0]
			b = plan[2 if way > 0.0 else 3]
		else:
			a = plan[2 if way > 0.0 else 5]
			b = plan[3 if way > 0.0 else 4]
		var along := (b - a).normalized()
		var out := Vector3(absf(along.y) * way, 0, -along.x * way)
		var turn := Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(along.x, 0, along.y).cross(Vector3.UP))
		var outward := 1.0 if turn.z.dot(out) > 0.0 else -1.0
		var y := deep * 0.55
		var paint := Blocks.material(metal)
		if model.handles == "bar":
			var from := a + along * 0.18
			var to := b - along * 0.18
			_add(HauntedShapes.tube(PackedVector3Array([Vector3(from.x, y, from.y) + out * 0.06, Vector3(to.x, y, to.y) + out * 0.06]), 0.014, paint), Vector3.ZERO, _body)
		for t: float in [0.14, 0.5, 0.86]:
			var on := a.lerp(b, t)
			var at := Vector3(on.x, y, on.y) + out * 0.012
			if model.handles == "rope":
				_add(HauntedShapes.tube(PackedVector3Array([Vector3(-0.08, 0.02, 0), Vector3(-0.07, -0.04, 0.03 * outward), Vector3(0, -0.075, 0.04 * outward), Vector3(0.07, -0.04, 0.03 * outward), Vector3(0.08, 0.02, 0)]), 0.012, paint, 6), at, _body, turn)
				continue
			_add(Blocks.rounded_mesh(Vector3(0.14 if model.handles == "bail" else 0.05, 0.07, 0.014), 0.006, metal), at, _body, turn)
			if model.handles == "bail":
				_add(HauntedShapes.tube(PackedVector3Array([Vector3(-0.055, 0.0, 0.012 * outward), Vector3(-0.055, -0.045, 0.03 * outward), Vector3(0.055, -0.045, 0.03 * outward), Vector3(0.055, 0.0, 0.012 * outward)]), 0.007, paint, 6), at, _body, turn)
			else:
				_add(Blocks.box_mesh(Vector3(0.02, 0.02, 0.05), metal), at + out * 0.025, _body, turn)


func _safety_bell() -> void:
	var brass := Blocks.material("haunted_brass")
	var at := Vector3(float(model.wide[0]) / 2.0 + 0.03, 0, -long / 2.0 + 0.16)
	_add(HauntedShapes.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0, deep + 0.38, 0), Vector3(0.03, deep + 0.44, 0), Vector3(0.08, deep + 0.43, 0)]), 0.008, brass), at, _body)
	_add(HauntedShapes.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.036, 0.02), Vector2(0.026, 0.05), Vector2(0.012, 0.065), Vector2(0, 0.068)]), brass), at + Vector3(0.08, deep + 0.355, 0), _body)
	_add(HauntedShapes.sphere(Vector3.ONE * 0.016, brass, 8), at + Vector3(0.08, deep + 0.35, 0), _body)
	_add(HauntedShapes.tube(PackedVector3Array([Vector3(0.08, deep + 0.36, 0), Vector3(0.05, deep + 0.1, 0.02), Vector3(-0.02, deep * 0.6, 0.02)]), 0.002, Blocks.material("#c9b48a r0.9"), 4), at, _body)
	_add(HauntedShapes.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.02, 0.4), Vector2(0.034, 0.44), Vector2(0.03, 0.44), Vector2(0.016, 0.4)]), brass, 12), Vector3(-at.x, deep * 0.4, at.z), _body)


func _make_lid() -> void:
	lid.position = Vector3(-_half, deep, 0)
	var shift := Vector3(_half, 0, 0)
	var wood: String = model.wood
	var dome := float(model.get("dome", 0.0))
	var still := Node3D.new() # The foot half of a split lid, which stays shut.
	_body.add_child(still)
	if dome > 0.0:
		var wide: float = float(model.wide[0]) / 2.0 + 0.012
		var outline := PackedVector2Array([Vector2(-wide, 0), Vector2(-wide, 0.03)])
		for i: int in range(1, 12):
			var angle := PI * i / 12.0
			outline.append(Vector2(-cos(angle) * wide * 0.96, 0.03 + pow(sin(angle), 0.75) * dome))
		outline.append_array([Vector2(wide, 0.03), Vector2(wide, 0)])
		var split: bool = model.get("split", false)
		var head := long * (0.5 if split else 1.0) + 0.024 - (0.006 if split else 0.0)
		var mesh := HauntedShapes.prism(outline, head, Blocks.material(wood))
		_add(mesh, shift + Vector3(0, 0.002, -long / 2.0 - 0.012 + head / 2.0), lid)
		_add(Blocks.box_mesh(Vector3(wide * 2 - 0.06, 0.012, head - 0.05), model.lining), shift + Vector3(0, -0.004, -long / 2.0 - 0.012 + head / 2.0), lid)
		if split:
			_add(mesh, Vector3(0, deep + 0.002, long / 2.0 + 0.012 - head / 2.0), still)
			for k: int in 3: # A spray of flowers on the foot.
				_add(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.06), Vector2(0.07, 0.1), Vector2(0.012, 0.05), Vector2(0, 0.045)]), Blocks.material("#e6dfcd r0.8"), 7),
						Vector3((k - 1) * 0.12, deep + dome + 0.03, long * 0.24 + (k % 2) * 0.12), still, Basis(Vector3(0.4, 0, -float(k - 1)).normalized(), 0.7))
				_add(HauntedShapes.sphere(Vector3(0.3, 0.03, 0.1), Blocks.material("#3f5238 r0.85"), 8), Vector3(0, deep + dome + 0.035, long * 0.26), still, Basis(Vector3.UP, k * 1.1))
	else:
		_lay(_plan(0.02), 0.024, 0.014, wood, lid, shift)
		_lay(_plan(-0.035), 0.018, 0.034, wood, lid, shift)
		_lay(_plan(-0.09), 0.012, 0.048, wood, lid, shift)
		_lay(_plan(-0.035), 0.012, -0.003, model.lining, lid, shift)
		if model.handles != "rope":
			_add(Blocks.rounded_mesh(Vector3(0.17, 0.008, 0.11), 0.003, model.metal), shift + Vector3(0, 0.058, -long * 0.2), lid)
		for i: int in 6: # Screws.
			var corner := _plan(-0.012)[i % _plan(0.0).size()]
			_add(HauntedShapes.sphere(Vector3(0.022, 0.012, 0.022), Blocks.material(model.metal), 8), shift + Vector3(corner.x, 0.028, corner.y), lid)
	HauntedJoin.merge(lid)
	HauntedJoin.merge(still)
	if not String(model.get("inside", "")).is_empty(): # Read from below, by whoever is lying there.
		var label := Label3D.new()
		label.text = model.inside
		label.font = Lettering.font("serif")
		label.font_size = 48
		label.outline_size = 0
		label.pixel_size = 0.02 / 48.0
		label.modulate = Color("1c1517") if Color(String(model.lining).left(7) if String(model.lining).begins_with("#") else "#301020").get_luminance() > 0.3 else Color("c9b48a")
		label.transform = Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), shift + Vector3(0, -0.012, -long / 2.0 + 0.36))
		label.visibility_range_end = 4.0
		lid.add_child(label)
