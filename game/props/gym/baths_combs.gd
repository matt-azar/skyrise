extends Prop
## A tall jar of combs in blue water. They come out dripping.


func _ready() -> void:
	handle("Take a comb", Vector3(0.14, 0.3, 0.14), Vector3(0, 0.15, 0), func(player: Player) -> void:
		if Hands.has(self, "gym_comb"):
			Hands.of(player).discard()
			sound("ice_drop", Vector3(0, 0.2, 0), -16.0, 1.2)
			return
		var held := Held.new(&"gym_comb", "Comb", Vector3(0.04, 0.17, 0.02))
		var made := BowlingAssembly.new()
		made.box(Vector3(0.007, 0.17, 0.004), Vector3(-0.012, 0.085, 0), "#1d1f24 r0.3")
		for i: int in 26:
			made.box(Vector3(0.024, 0.0022, 0.0025), Vector3(0.003, 0.012 + i * 0.0058, 0), "#1d1f24 r0.3")
		part(made.build(), Vector3.ZERO, held)
		held.verb = "Comb your hair"
		held.on_use = func(by: Player) -> void:
			var lines: Array = GymBaths.data().says.comb
			held.data["used"] = int(held.data.get("used", -1)) + 1
			Sounds.play(by, "hotel_scribble", Vector3(0, 1.6, 0), -16.0, 0.6)
			Captions.say(by, lines[int(held.data.used) % lines.size()])
			var rest := held.rotation.x
			var stroke := held.create_tween().set_trans(Tween.TRANS_SINE)
			stroke.tween_property(held, "rotation:x", rest + 0.9, 0.2)
			stroke.tween_property(held, "rotation:x", rest, 0.4)
		sound("ice_drop", Vector3(0, 0.2, 0), -14.0, 0.9)
		Hands.of(player).take(held))
