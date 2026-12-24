extends Prop
## Queequeg's grego on the back of a chair. The pocket always has shavings in it.

var _asked := 0


func _ready() -> void:
	var coat := MobyInnParts.add(self, "coat", Vector3(0, 1.12, -0.235), null, "#5a5348")
	coat.scale = Vector3(0.92, 0.92, 0.9)
	coat.rotation = Vector3(0, PI, 0)
	handle("Feel in the pocket", Vector3(0.6, 0.8, 0.22), Vector3(0, 0.72, -0.33), func(player: Player) -> void:
		sound("hotel_sheets", Vector3(0, 0.7, -0.3), -12.0)
		_asked += 1
		if Hands.has(self, "shavings"):
			Hands.of(player).discard()
			return
		MobyInnParts.give_shavings(player)
		Captions.say(self, "“A double handful of shavings out of his grego pocket.” They are for somebody." if _asked == 1 else "There are always more."))
