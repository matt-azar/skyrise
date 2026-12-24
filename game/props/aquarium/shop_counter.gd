extends Prop
## The shop's counter: a till that rings up whatever is held, and a bell.


func _ready() -> void:
	ShopKit.shut_till(self)
	handle("Ring it up", Vector3(0.5, 0.6, 0.5), Vector3(-0.6, 1.33, 0), _ring_up)
	handle("Ring the bell", Vector3(0.14, 0.14, 0.14), Vector3(0.18, 1.08, 0.1), _ring)


func _ring_up(player: Player) -> void:
	var held := Hands.of(player).item
	ShopKit.ring_till(self)
	if held == null:
		Captions.say(self, "No sale.")
	elif held.data.has("paid"):
		Captions.say(self, "This is already paid for.")
	else:
		held.data["paid"] = true
		Captions.say(self, "%s. Paid." % held.title)


func _ring(_player: Player) -> void:
	sound("order_bell", Vector3(0.18, 1.08, 0.1), -4.0)
