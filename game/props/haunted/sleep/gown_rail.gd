extends HauntedSleep
## Mourning gowns on a rail, waiting to be collected. They can be pushed along.

const TAGS: Array[String] = ["Mrs. Voss, first year.", "Mrs. Voss, second year.", "Mrs. Voss, red. She was very well by then.", "Miss Lunt. Paid. Never worn.", "This one is a coat. There are arms in it. No: sleeves.", "No name. Your size."]

var _gowns: Array[Node3D] = []
var _at := 0
var _moved := false


func _ready() -> void:
	var paints: Array[String] = ["haunted_velvet_black", "#565160 r0.95", "#7a1c22 r0.85", "#15131a r0.9", "#2a2430 r0.95", "haunted_velvet_plum"]
	for i: int in paints.size():
		var gown := pivot(Vector3(-0.44 + 0.13 * i, 0, 0))
		tube([Vector3(0, 1.66, 0), Vector3(0, 1.62, 0)] as Array[Vector3], 0.003, "haunted_iron", gown)
		part(folded([Vector2(0.36, 0.14), Vector2(0.3, 0.6), Vector2(0.2, 1.0), Vector2(0.17, 1.2), Vector2(0.22, 1.42), Vector2(0.2, 1.53), Vector2(0.05, 1.62)] as Array[Vector2], Vector2(0.24, 0.8), 8, 0.12, cloth(paints[i])), Vector3.ZERO, gown)
		for side: float in [-1.0, 1.0]:
			tube([Vector3(0, 1.48, side * 0.17), Vector3(0.02, 1.2, side * 0.23), Vector3(0.0, 0.94, side * 0.22)] as Array[Vector3], 0.035, paints[i], gown)
		fuse(gown)
		_gowns.append(gown)
	handle("Look through the gowns", Vector3(1.1, 1.4, 0.44), Vector3(0, 1.0, 0), func(_player: Player) -> void:
		sound("hotel_coat_rail", Vector3(0, 1.66, 0), -12.0)
		Captions.say(self, TAGS[_at])
		_at += 1
		if _at >= _gowns.size():
			_at = 0
			_moved = not _moved
		for i: int in _gowns.size(): # A gap opens at the one being looked at.
			var goal := -0.5 + 0.1 * i + (0.42 if i >= _at and _at > 0 else 0.0)
			create_tween().tween_property(_gowns[i], "position:x", goal, 0.4).set_trans(Tween.TRANS_SINE))
