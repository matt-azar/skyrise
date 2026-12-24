class_name SchoolDoorway
extends Prop
## A classroom door in its steel frame, for a gap in a wall. Its floor data gives
## the gap's size. The room's number goes on the wall beside it.

## A door that is maple with a tall pane of wired glass.
class Leaf extends Door:
	static var _skins: Dictionary[float, ArrayMesh] = {} # By width.

	func _ready() -> void:
		super()
		(_hinge.get_node(^"Leaf") as Node3D).hide()
		for old: Node in _hinge.get_children():
			if String(old.name).begins_with("Handle"):
				(old as Node3D).hide()
		var skin := MeshInstance3D.new()
		skin.name = "Skin"
		if not _skins.has(width):
			_skins[width] = _skin(width - 0.01, height - 0.015)
		skin.mesh = _skins[width]
		skin.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_hinge.add_child(skin)

	func _skin(w: float, h: float) -> ArrayMesh:
		var glass := Rect2(w - 0.34, 1.0, 0.18, 0.78) # x, y, width and height.
		var pieces: Array[Array] = []
		for piece: Array in [
				[Vector3(glass.position.x, h, THICKNESS), Vector3(glass.position.x / 2.0, h / 2.0, 0)],
				[Vector3(w - glass.end.x, h, THICKNESS), Vector3((w + glass.end.x) / 2.0, h / 2.0, 0)],
				[Vector3(glass.size.x, glass.position.y, THICKNESS), Vector3(glass.get_center().x, glass.position.y / 2.0, 0)],
				[Vector3(glass.size.x, h - glass.end.y, THICKNESS), Vector3(glass.get_center().x, (h + glass.end.y) / 2.0, 0)]]:
			pieces.append([Blocks.box_mesh(piece[0], "maple"), SchoolKit.at(piece[1].x, piece[1].y, piece[1].z)])
		var middle := Vector3(glass.get_center().x, glass.get_center().y, 0)
		pieces.append([Blocks.box_mesh(Vector3(glass.size.x, glass.size.y, 0.006), "#a9c4bb r0.12 a0.28"), SchoolKit.at(middle.x, middle.y, 0)])
		for i: int in 9: # The wire in the glass.
			for side: float in [-1.0, 1.0]:
				var y := glass.position.y + 0.05 + i * 0.085
				pieces.append([Blocks.box_mesh(Vector3(glass.size.x * 1.36, 0.0016, 0.0016), SchoolKit.STEEL), SchoolKit.at(middle.x, y, 0.001, Vector3(0, 0, side * 0.74))])
		for side: float in [-1.0, 1.0]:
			pieces.append([Blocks.box_mesh(Vector3(w - 0.08, 0.2, 0.002), SchoolKit.CHROME), SchoolKit.at(w / 2.0, 0.13, side * 0.0235)])
			pieces.append([Shapes.sphere(Vector3(0.058, 0.058, 0.05), Blocks.material("#b08a3c r0.28 m1"), 12), SchoolKit.at(w - 0.075, 1.0, side * 0.062)])
			pieces.append([Blocks.cylinder_mesh(Vector3(0.05, 0.01, 0.05), "#b08a3c r0.28 m1"), SchoolKit.at(w - 0.075, 1.0, side * 0.027, Vector3(PI / 2.0, 0, 0))])
			for edge: Array in [[Vector3(glass.size.x + 0.03, 0.016, 0.004), 0.0, glass.size.y / 2.0], [Vector3(0.016, glass.size.y, 0.004), glass.size.x / 2.0, 0.0]]:
				for way: float in [-1.0, 1.0]:
					pieces.append([Blocks.box_mesh(edge[0], SchoolKit.STEEL), SchoolKit.at(middle.x + way * float(edge[1]), middle.y + way * float(edge[2]), side * 0.0235)])
		return SchoolKit.join(pieces)

	func _swing(opening: bool, angle: float, instant: bool) -> void:
		if opening and not instant:
			Sounds.play(self, "school_latch", Vector3(0, 1, 0), -10.0)
		super(opening, angle, instant)


@export var width := 1.0
@export var height := 2.15
@export var number := ""
@export var label := ""
## Two leaves instead of one.
@export var double := false
## A class is in there, until the door opens.
@export var class_inside := false

var leaves: Array[Leaf] = []

var _murmur: AudioStreamPlayer3D
var _quiet_for := 0.0


func _ready() -> void:
	var one := width / 2.0 if double else width
	for i: int in 2 if double else 1:
		var leaf := Leaf.new()
		leaf.name = "Leaf%d" % (i + 1)
		leaf.width = one
		leaf.height = height
		leaf.position.x = (-one / 2.0 if i == 0 else one / 2.0) if double else 0.0
		leaf.rotation.y = PI if i == 1 else 0.0
		add_child(leaf)
		leaves.append(leaf)
	var frame: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		frame.append([Blocks.box_mesh(Vector3(0.05, height + 0.05, 0.25), SchoolKit.TEAL), SchoolKit.at(side * (width / 2.0 + 0.012), (height + 0.05) / 2.0, 0)])
	frame.append([Blocks.box_mesh(Vector3(width + 0.074, 0.05, 0.25), SchoolKit.TEAL), SchoolKit.at(0, height + 0.025, 0)])
	part(SchoolKit.join(frame), Vector3.ZERO)
	if not number.is_empty():
		for side: float in [1.0, -1.0]:
			var plate := pivot(Vector3(0, height + 0.24, side * 0.105))
			plate.rotation.y = 0.0 if side > 0.0 else PI
			rounded(Vector3(0.34 if label.is_empty() else 0.72, 0.17, 0.016), 0.005, Vector3.ZERO, SchoolKit.TEAL, plate)
			words(number if label.is_empty() else number + "   " + label, 0.12 if label.is_empty() else 0.075, Vector3(0, 0, 0.01), Color("f0e6c8"), "bold", plate)
	set_process(class_inside)
	if class_inside:
		_murmur = loop("loop_school_class", Vector3(0, 1.4, -1.5), -4.0, 11.0)
		_murmur.unit_size = 3.0


func is_open() -> bool:
	return leaves.any(func(leaf: Leaf) -> bool: return leaf.is_open)


## The class goes on only while the door is shut and nobody has come in.
func _process(delta: float) -> void:
	var player := SchoolKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var alone := not is_open() and at.z > 0.0 and absf(at.y) < 1.5
	if not alone:
		if _murmur.playing:
			_murmur.stop()
			_quiet_for = 0.0
			if is_open():
				fact("school_class")
		return
	_quiet_for += delta
	if not _murmur.playing and _quiet_for > 7.0 and Vector2(at.x, at.z).length() < 12.0:
		_murmur.play(randf() * 20.0)
		get_tree().call_group(&"school_class_desks", &"take_one_down")


func is_murmuring() -> bool:
	return _murmur != null and _murmur.playing
