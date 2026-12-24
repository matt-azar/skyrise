extends Prop
## A brass slot for outgoing mail. It takes postcards and parcels, and what goes
## in may come back: see "needs" in the mailboxes of data/lobby.json.

var _flap: Node3D


func _ready() -> void:
	rounded(Vector3(0.36, 0.3, 0.02), 0.006, Vector3(0, 0, 0.01), Lobby.BRASS)
	box(Vector3(0.28, 0.07, 0.003), Vector3(0, -0.02, 0.0205), Lobby.BLACK)
	Lobby.merge(self)
	words("OUTGOING MAIL", 0.027, Vector3(0, 0.08, 0.0215), Color("17130b"), "deco")
	words("ALL FLOORS", 0.016, Vector3(0, -0.1, 0.0215), Color("17130b"), "sign")
	_flap = pivot(Vector3(0, 0.018, 0.024))
	rounded(Vector3(0.285, 0.078, 0.006), 0.002, Vector3(0, -0.038, 0), "#c4aa7c r0.25 m1", _flap)
	handle("Post something", Vector3(0.36, 0.3, 0.07), Vector3(0, 0, 0.03), _post)


func _post(player: Player) -> void:
	var hands := Hands.of(player)
	var swing := create_tween()
	swing.tween_property(_flap, "rotation:x", -1.0, 0.14)
	swing.tween_interval(0.25)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.12)
	swing.tween_callback(sound.bind("mailbox_shut", Vector3.ZERO, -12.0, 1.4))
	sound("mailbox_open", Vector3.ZERO, -14.0, 1.2)
	if hands.item == null or not hands.item.data.get("stampable", false):
		return
	if hands.item.id == &"postcard":
		Facts.put("lobby.mailed", int(Facts.value("lobby.mailed", 0)) + 1)
	Captions.say(self, "It falls for a long time." if hands.item.data.has("stamped") else "It falls. It was not stamped.")
	hands.discard()
