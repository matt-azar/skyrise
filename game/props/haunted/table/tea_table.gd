extends Prop
## The servants' table, with a card for whoever is on duty, a sugar bowl, and a
## lamp to turn up and down.

var lit := true

var _flame: HauntedFlame
var _handle: Interactable


func _ready() -> void:
	remember()
	var lamp_at := Vector3(0, 0.728, 0)
	var stand := pivot(lamp_at)
	HauntedSupper.oil_lamp(stand)
	_flame = HauntedFlame.add_to(stand, Vector3(0, 0.165, 0), 1.6, 0.85, 4.8)
	_handle = handle("", Vector3(0.14, 0.38, 0.14), lamp_at + Vector3(0, 0.19, 0), func(_by: Player) -> void: set_lit(not lit, true))
	HotelFood.model(self, "tea_set_01", Vector3(0.25, 0.728, 0.27), ["tea_set_01_sugar_cup_01"])
	handle("Take a sugar lump", Vector3(0.14, 0.1, 0.14), Vector3(0.16, 0.77, 0.32), func(_by: Player) -> void:
		sound("ice", Vector3(0.16, 0.8, 0.3), -16.0, 1.5)
		Captions.say(self, ["Sweet, once.", "A small hand takes one too.", "One lump. The bowl counts them."].pick_random()))
	set_lit(true)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_flame.lit = now
	_handle.prompt = "Blow out the lamp" if now else "Light the lamp"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 1, 0), -12.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
