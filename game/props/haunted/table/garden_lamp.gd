extends Prop
## A lamp on the wicker table, and a cup left half full.

var lit := true

var _flame: HauntedFlame
var _handle: Interactable


func _ready() -> void:
	remember()
	var at := Vector3(-0.1, 0.533, 0)
	HauntedSupper.oil_lamp(pivot(at))
	_flame = HauntedFlame.add_to(self, at + Vector3(0, 0.165, 0), 1.6, 0.9, 5.0)
	_handle = handle("", Vector3(0.2, 0.3, 0.2), at + Vector3(0, 0.15, 0), func(_by: Player) -> void:
		set_lit(not lit)
		sound("hotel_match" if lit else "hotel_snuff", at, -12.0))
	HotelFood.model(self, "tea_set_01", Vector3(0.0, 0.533, 0.03), ["tea_set_01_cup_small_01"])
	handle("Finish the tea", Vector3(0.14, 0.12, 0.14), Vector3(0.155, 0.58, 0.075), func(_by: Player) -> void:
		sound("penthouse_sip", Vector3(0.15, 0.6, 0), -10.0)
		Captions.say(self, ["Still hot. Somebody was just here.", "Two sugars. Not yours, then.", "There is always exactly half a cup."].pick_random()))
	set_lit(true)


func set_lit(now: bool) -> void:
	lit = now
	_flame.lit = now
	_handle.prompt = "Blow out the lamp" if now else "Light the lamp"


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
