extends HauntedSleep
## Mourning gowns on a rail, waiting to be collected. They can be pushed along.

const TAGS: Array[String] = ["Mrs. Voss, first year.", "Mrs. Voss, second year.", "Mrs. Voss, red.", "Miss Lunt. Paid. Not collected.", "A man's overcoat.", "There is no name on this tag."]
const DRESSES := "res://art/models/evening_gowns/evening_gowns.glb" # From tools/assets/evening_things.py.
const GOWNS: Array[String] = ["hung_black", "hung_gray", "hung_red", "hung_black", "hung_gray", "hung_plum"]

var _gowns: Array[Node3D] = []
var _at := 0
var _moved := false


func _ready() -> void:
	for i: int in GOWNS.size():
		var gown := pivot(Vector3(-0.44 + 0.13 * i, 0, 0))
		MadeModel.add(gown, DRESSES, GOWNS[i], Vector3.ZERO, Vector3(0, 90, 0))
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
