extends Prop
## The shop's counter: a till that approves of whatever is held up to it, and a
## bell that something answers.

var _rings := 0
var _busy := false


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
		Captions.say(self, "Already paid.")
	else:
		held.data["paid"] = true
		Captions.say(self, "%s. Paid, by an earlier visitor." % held.title)


func _ring(_player: Player) -> void:
	sound("order_bell", Vector3(0.18, 1.08, 0.1), -4.0)
	_rings += 1
	if _busy or _rings % 3 != 0:
		return
	_busy = true
	await get_tree().create_timer(3.4, false).timeout
	sound("order_bell", Vector3(0, 0, -9.0), -12.0, 0.94) # Somewhere past the wall.
	_busy = false
