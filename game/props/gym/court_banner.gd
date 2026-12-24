extends Prop
## A felt banner hung high: a year and a title, or a retired number. The origin is
## its bottom middle; it faces +Z.

@export var top := "CLUB CHAMPIONS"
@export var big := "1975"
@export var below := "BASKETBALL"


func _ready() -> void:
	var ink := Color("f1ece0")
	var z := 0.024
	words(top, 0.13, Vector3(0, 2.02, z), ink, "round")
	words(big, 0.62 if big.length() > 2 else 0.95, Vector3(0, 1.36, z), ink, "bold")
	words(below, 0.13, Vector3(0, 0.62, z), ink, "round")
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).ignore_occlusion_culling = true # So near the wall, it would hide them.
