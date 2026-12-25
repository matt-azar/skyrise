extends Prop
## A blue-green box on a post. Cards go in. They are returned to the office.

var _flap: Node3D
var _handle: Interactable


func _ready() -> void:
	_flap = pivot(Vector3(0, 1.17, 0.215))
	rounded(Vector3(0.36, 0.13, 0.012), 0.005, Vector3(0, -0.065, 0), "#0e6e6c r0.35 m0.3", _flap)
	box(Vector3(0.2, 0.016, 0.03), Vector3(0, -0.1, 0.02), "chrome", _flap)
	words("U.S. MAIL", 0.045, Vector3(0, 0.86, 0.222), Color(0.8, 0.86, 0.84), "sign")
	words("COLLECTION\n5 PM DAILY", 0.024, Vector3(0, 0.76, 0.222), Color(0.7, 0.78, 0.76), "sign_light")
	_handle = handle("Open the mailbox", Vector3(0.42, 0.3, 0.14), Vector3(0, 1.12, 0.22), _use)


func _use(player: Player) -> void:
	sound("mailbox_open", Vector3(0, 1.1, 0.2), -8.0)
	var move := create_tween()
	move.tween_property(_flap, "rotation:x", -1.2, 0.18)
	move.tween_interval(0.5)
	move.tween_property(_flap, "rotation:x", 0.0, 0.2)
	move.tween_callback(func() -> void: sound("mailbox_shut", Vector3(0, 1.1, 0.2), -8.0))
	var card := Hands.carried(self)
	if card == null or not card.data.has("words"):
		Captions.say(self, "The mailbox is empty.")
		return
	if String(card.data["words"]).is_empty():
		Captions.say(self, "The card is blank. There is a pen in the store.")
		return
	RestStop.of(self).put(&"posted", {"design": card.data["design"], "words": card.data["words"]})
	Hands.of(player).discard()
	Captions.say(self, "The postcard is in the mailbox.")
	fact("reststop_posted")
