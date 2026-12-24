extends Prop
## The lost-and-found box. Something different is on top each time.

var _next := 0


func _ready() -> void:
	remember()
	handle("Look through the box", Vector3(0.62, 0.3, 0.44), Vector3(0, 0.86, 0), func(player: Player) -> void:
		var hands := Hands.of(player)
		if hands.item != null and String(hands.item.id).begins_with("gym_"):
			sound("carton_open", Vector3(0, 0.8, 0), -10.0, 1.2)
			Captions.say(self, "The %s goes in the box. Somebody will come." % hands.item.title.to_lower())
			hands.discard()
			return
		var things: Array = GymBaths.data().lost
		var thing: Dictionary = things[_next % things.size()]
		_next += 1
		sound("rustle", Vector3(0, 0.8, 0), -8.0)
		var spot := pivot(Vector3.ZERO)
		var size := GymBathsThings._draw(String(thing.look), spot, String(thing.color))
		spot.queue_free()
		Captions.say(self, thing.say)
		hands.take(GymBathsThings.item(thing, size)))


func capture() -> Variant:
	return _next


func restore(state: Variant) -> void:
	_next = int(state)
