class_name HotelUnseenCat
extends HotelStory
## The bowl of Mrs. Strand's cat, Biscuit. It can be filled, and is empty by
## the player's next visit. The origin is under the bowl.

var full := false

var _milk: MeshInstance3D
var _bowl: Interactable


func _ready() -> void:
	_milk = cylinder(0.062, 0.004, Vector3(0, 0.032, 0), "#f6f1e4 r0.25")
	_bowl = handle("Fill the bowl", Vector3(0.24, 0.16, 0.2), Vector3(0.05, 0.08, 0), func(_by: Player) -> void: _fill())
	begin_story()
	_show_kept()


func _show_kept() -> void:
	full = bool(kept.get("full", false))
	_milk.visible = full
	_bowl.prompt = "Look at the bowl" if full else "Fill the bowl"


func _entered(visit: bool) -> void:
	if visit and full:
		kept["full"] = false
		_show_kept()


func _fill() -> void:
	if full:
		Captions.say(self, "The name on the bowl is Biscuit.")
		return
	kept["full"] = true
	sound("hotel_slosh", Vector3.ZERO, -16.0, 1.4)
	_show_kept()
