class_name CathedralChoirChest
extends Prop
## The vestry chest in the south aisle, with what the high altar wears. The flowers
## stand on the stool beside it.

const TITLES: Dictionary[String, String] = {"frontal": "White and gold frontal", "linen": "Fair linen", "candles": "Six brass candlesticks", "flowers": "Two jars of flowers"}
const PLACES: Dictionary[String, Vector3] = {"frontal": Vector3(-0.42, 0.50, 0.29), "linen": Vector3(-0.02, 0.50, 0.29), "candles": Vector3(0.40, 0.50, 0.055), "flowers": Vector3(1.12, 0.64, 0.29)}

var is_open := false

var _hinge: Node3D
var _lid: Interactable
var _things: Dictionary[String, Node3D] = {}
var _takes: Dictionary[String, Interactable] = {}


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(0, 0.74, 0.03))
	rounded(Vector3(1.62, 0.05, 0.58), 0.014, Vector3(0, 0.025, 0.28), "cathedral_oak_loose", _hinge)
	for x: float in [-0.55, 0.55]:
		box(Vector3(0.05, 0.008, 0.56), Vector3(x, 0.053, 0.28), "cathedral_iron", _hinge)
	rounded(Vector3(0.09, 0.10, 0.012), 0.004, Vector3(0, -0.02, 0.575), "cathedral_iron", _hinge)
	_lid = handle("", Vector3(1.62, 0.10, 0.10), Vector3(0, 0.0, 0.57), func(_player: Player) -> void: _swing(not is_open), _hinge)
	for id: String in CathedralChoirAltar.ORDER:
		_things[id] = _make(id)
		add_child(_things[id])
		_things[id].position = PLACES[id]
		if id == "candles": # They lie down in there.
			_things[id].rotation = Vector3(PI / 2.0, 0, 0)
		_takes[id] = handle("Take the %s" % {"frontal": "frontal", "linen": "fair linen", "candles": "candles", "flowers": "flowers"}[id], Vector3(0.27, 0.2, 0.44), Vector3(PLACES[id].x, 0.66 if id != "flowers" else 0.8, 0.29), func(player: Player) -> void: _take(id, player))
	_swing(false, true)
	FloorManager.when_complete(_show)


static func _make(id: String) -> Node3D:
	var made := Node3D.new()
	var add := func(mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> void:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = at
		node.rotation = turn
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		made.add_child(node)
	match id:
		"frontal": # Rolled, never folded
			add.call(Blocks.cylinder_mesh(Vector3(0.13, 0.42, 0.13), "#dcd2b8 r0.8"), Vector3(0, 0.07, 0), Vector3(PI / 2.0, 0, 0))
			for z: float in [-0.14, 0.14]:
				add.call(Blocks.cylinder_mesh(Vector3(0.134, 0.02, 0.134), "#a98a45 r0.6 m0.3"), Vector3(0, 0.07, z), Vector3(PI / 2.0, 0, 0))
			add.call(Blocks.cylinder_mesh(Vector3(0.136, 0.045, 0.136), "#b28840 r0.6 m0.4"), Vector3(0, 0.07, 0.195), Vector3(PI / 2.0, 0, 0))
		"linen":
			for i: int in 4:
				add.call(Blocks.rounded_mesh(Vector3(0.30 - i * 0.004, 0.028, 0.40), 0.011, "#dcd7ca r0.95"), Vector3(i * 0.002, 0.014 + i * 0.028, 0))
			add.call(Blocks.box_mesh(Vector3(0.302, 0.004, 0.03), "#b9b3a2 r0.95"), Vector3(0, 0.114, 0.1))
		_:
			var places: Array[Vector3] = [Vector3(-0.02, 0, -0.12), Vector3(0.02, 0, 0.12)]
			if id == "candles":
				places = [Vector3(-0.09, 0, 0), Vector3(0, 0, 0), Vector3(0.09, 0, 0), Vector3(-0.09, 0, -0.09), Vector3(0, 0, -0.09), Vector3(0.09, 0, -0.09)]
			var model := load("res://art/models/cathedral/choir_%s.glb" % ("candlestick" if id == "candles" else "flowers")) as PackedScene
			for place: Vector3 in places:
				var one := model.instantiate() as Node3D
				one.position = place
				one.scale = Vector3.ONE * (0.66 if id == "candles" else 0.85)
				made.add_child(one)
	return made


func _take(id: String, player: Player) -> void:
	var held := Held.new(StringName("cathedral_choir:" + id), TITLES[id], Vector3(0.3, 0.15, 0.4))
	held.add_child(_make(id))
	held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.24, -0.40, -0.62))
	var hands := Hands.of(player)
	if hands.item != null and String(hands.item.id).begins_with("cathedral_choir:"):
		hands.discard() # Back into the chest.
	hands.take(held)
	sound("cathedral_choir_brass" if id == "candles" else "cathedral_choir_cloth", PLACES[id], -8.0)
	_show()


func _altar() -> CathedralChoirAltar:
	return get_tree().get_first_node_in_group(CathedralChoirAltar.GROUP) as CathedralChoirAltar


## Things put down somewhere can always be found in the chest again, until they are laid.
func _show() -> void:
	var altar := _altar()
	var laid := altar.laid if altar != null else 0
	for i: int in CathedralChoirAltar.ORDER.size():
		var id := CathedralChoirAltar.ORDER[i]
		var is_here := i >= laid and not Hands.has(self, "cathedral_choir:" + id)
		_things[id].visible = is_here
		_takes[id].enabled = is_here and (is_open or id == "flowers")


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_lid.prompt = "Close the chest" if now else "Open the chest"
	if is_inside_tree() and not instant:
		_show()
		sound("cathedral_choir_lid", Vector3(0, 0.75, 0.1), -4.0)
		create_tween().tween_property(_hinge, ^"rotation:x", deg_to_rad(-100.0) if now else 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	else:
		_hinge.rotation.x = deg_to_rad(-100.0) if now else 0.0
	for id: String in ["frontal", "linen", "candles"]:
		_takes[id].enabled = _takes[id].enabled and now


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
	_show()
