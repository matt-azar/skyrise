extends Prop
## Where the waiters check their bow ties before the door.

var _looks := 0


func _ready() -> void:
	handle("Check your bow tie", Vector3(0.62, 1.1, 0.1), Vector3(0, 1.62, 0.05), func(_player: Player) -> void:
		sound("hotel_sheet", Vector3(0, 1.6, 0.1), -22.0, 1.8)
		Captions.say(self, _line(), 4.5)
		_looks += 1)


func _line() -> String:
	var restaurant := Personne.of(self)
	var worn: Dictionary = restaurant.memory.get("kitchen", {}) if restaurant != null else {}
	var apron := bool(worn.get("apron", false))
	var gloves := bool(worn.get("gloves", false))
	if apron and gloves:
		return ["Apron, gloves, tie. The mirror shows a waiter. It does not say which.", "Perfect. Anselme would nod. It would last a second."][_looks % 2]
	if apron:
		return "The apron is right. The hands are bare. He would notice."
	if gloves:
		return "White gloves and no apron. A burglar, or a conjuror."
	return ["The tie is straight. You are not wearing a tie.", "The glass shows the passage, and both its doors. It is taking its time over you.", "Straight. Whoever looked before you was taller."][_looks % 3]
