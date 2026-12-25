class_name SchoolDoorway
extends Prop
## A classroom door in its steel frame, for a gap in a wall. Its floor data gives
## the gap's size. The room's number goes on the wall beside it.

## A door that is maple with a tall pane of wired glass.
class Leaf extends Door:
	func _ready() -> void:
		super()
		(_hinge.get_node(^"Leaf") as Node3D).hide()
		for old: Node in _hinge.get_children():
			if String(old.name).begins_with("Handle"):
				(old as Node3D).hide()
		for id: String in ["Leaf", "Pane"]:
			var skin := MeshInstance3D.new()
			skin.name = "Skin" + id
			skin.mesh = SchoolKit.shape("doors/doors", id)
			skin.scale.x = width # The model is a meter wide.
			skin.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			_hinge.add_child(skin)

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
## Not used any more. Still in the floor's data, so that its baked light stays good.
@export var class_inside := false

var leaves: Array[Leaf] = []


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
	part(SchoolKit.shape("doors/doors", "FrameWide" if double else "Frame"), Vector3.ZERO)
	if not number.is_empty():
		var short := number.length() < 4
		for side: float in [1.0, -1.0]:
			var plate := pivot(Vector3(0, height + 0.24, side * 0.1))
			plate.rotation.y = 0.0 if side > 0.0 else PI
			part(SchoolKit.shape("doors/doors", "Plate" if short else "PlateWide"), Vector3.ZERO, plate)
			words(number if label.is_empty() else number + "   " + label, 0.12 if label.is_empty() else 0.075, Vector3(0, 0, 0.0155), Color("f0e6c8"), "bold", plate)


func is_open() -> bool:
	return leaves.any(func(leaf: Leaf) -> bool: return leaf.is_open)
