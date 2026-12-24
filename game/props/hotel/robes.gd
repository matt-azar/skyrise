class_name HotelRobes
extends HotelStory
## Two robes on their hooks. Something is in one of the pockets.

@export var backward := false

var _piece_taken := false


func _ready() -> void:
	for i: int in 2:
		var side := -0.17 if i == 0 else 0.17
		handle("Search %s robe" % (["his", "her"][i] if not backward else ["her", "his"][i]), Vector3(0.28, 0.9, 0.14), Vector3(side, 1.15, 0.1), func(by: Player) -> void: _search(i, by))
	begin_story()


func _search(which: int, by: Player) -> void:
	sound("hotel_sheet", Vector3(0, 1.1, 0.1), -24.0, 1.8)
	if which == 0:
		Captions.say(self, "A key tag for 4042. It is from this hotel." if backward else "A key tag for 2404. The room number has been scratched out and written in again.")
		return
	if kept.get("given", false) or shared().get("harrow_piece", false) or Hands.has(self, "jigsaw_piece"):
		Captions.say(self, "Empty now, and a little damp.")
		return
	if backward:
		Captions.say(self, "A note. It says: You were right about the pocket.")
		return
	Hands.of(by).take(HotelJigsaw.make_piece())
	Captions.say(self, "One piece of a jigsaw. It has a red window on it.")
