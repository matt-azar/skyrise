extends "res://game/props/bowling/bar_register.gd"
## The bar's till. Ringing it up says what the tables have left tonight.


func _init() -> void:
	slip = "jazz_bar/breakage"


func _slide(now: bool, instant := false) -> void:
	super(now, instant)
	if now and not instant:
		var cents := int(LullBarDrinks.memory(self).get("cents", 0))
		Captions.say(self, "NO SALE. The tables have left nothing yet." if cents == 0 else "Tips tonight: %s." % LullBarService.money(cents))
