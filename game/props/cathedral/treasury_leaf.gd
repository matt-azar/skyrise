class_name CathedralTreasuryLeaf
extends Prop
## Doors, lids and gates of wood, iron or silver. Each of `leaves` has a "size", the "hinge" it
## turns about, its "middle" from there, an "angle" in degrees and an "axis", x or y. With "bars"
## it is an iron gate, and it is solid while shut.

@export var leaves: Array = []
@export var title := "door"
@export var material := "cathedral_oak_loose"
@export var open := false
@export var plays := "cathedral_treasury_crate"
## Said the first time it is opened.
@export var says := ""

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _solid: Array[CollisionShape3D] = []
var _seen := false


func _ready() -> void:
	remember()
	for leaf: Dictionary in leaves:
		var size := _vector(leaf.size)
		var middle := _vector(leaf.middle)
		var hinge := pivot(_vector(leaf.hinge))
		if leaf.get("bars", false):
			_make_bars(size, middle, hinge)
		else:
			rounded(size, size[size.min_axis_index()] * 0.2, middle, String(leaf.get("material", material)), hinge)
			for band: Array in leaf.get("bands", []): # [size, at, material]
				box(_vector(band[0]), middle + _vector(band[1]), band[2], hinge)
		_hinges.append(hinge)
		_handles.append(handle("", size.max(Vector3.ONE * 0.05) + Vector3.ONE * 0.02, middle, func(_player: Player) -> void: turn(not open), hinge))
	turn(open, true)


func _vector(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])


func _make_bars(size: Vector3, middle: Vector3, hinge: Node3D) -> void:
	const IRON := "cathedral_iron"
	var count := roundi(size.x / 0.11)
	for i: int in count + 1:
		var x := middle.x - size.x / 2.0 + size.x * i / count
		var thick := i == 0 or i == count
		cylinder(0.016 if thick else 0.008, size.y, Vector3(x, middle.y, 0), IRON, hinge)
		if not thick:
			ball(0.017, Vector3(x, middle.y + 0.18, 0), IRON, hinge)
	for y: float in [-0.5, -0.12, 0.5]:
		box(Vector3(size.x, 0.045, 0.014), middle + Vector3(0, size.y * y, 0), IRON, hinge)
	var body := StaticBody3D.new()
	hinge.add_child(body)
	Blocks.add_shape(body, "Shape", size, middle)
	_solid.append(body.get_node(^"Shape") as CollisionShape3D)


func turn(now: bool, instant := false) -> void:
	open = now
	for i: int in _hinges.size():
		var leaf: Dictionary = leaves[i]
		_handles[i].prompt = ("Close the " if now else "Open the ") + title
		var to := deg_to_rad(float(leaf.angle)) if now else 0.0
		var axis := "rotation:" + String(leaf.get("axis", "y"))
		if instant:
			_hinges[i].set_indexed(NodePath(axis), to)
		else:
			create_tween().tween_property(_hinges[i], axis, to, 0.9 if not _solid.is_empty() else 0.5).set_trans(Tween.TRANS_SINE)
	for shape: CollisionShape3D in _solid: # Open leaves are out of the way, and must never shut anyone in.
		shape.disabled = now
	if instant:
		return
	sound(plays, _hinges[0].position, -8.0, 1.0 if now else 0.92)
	if now and not _seen:
		_seen = true
		if not says.is_empty():
			Captions.say(self, says)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	turn(bool(state), true)
