extends Prop
## Where the waiters check their uniform before the door.


func _ready() -> void:
	handle("Check your uniform", Vector3(0.62, 1.1, 0.1), Vector3(0, 1.62, 0.05), func(_player: Player) -> void:
		sound("hotel_sheet", Vector3(0, 1.6, 0.1), -22.0, 1.8)
		Captions.say(self, _line()))


func _line() -> String:
	var restaurant := Personne.of(self)
	var worn: Dictionary = restaurant.memory.get("kitchen", {}) if restaurant != null else {}
	var apron := bool(worn.get("apron", false))
	var gloves := bool(worn.get("gloves", false))
	if apron and gloves:
		return "You are wearing the apron and the gloves."
	if apron:
		return "You are wearing the apron, but not the gloves."
	if gloves:
		return "You are wearing the gloves, but not an apron."
	return "You are not in uniform. The aprons and gloves are by the kitchen door."
