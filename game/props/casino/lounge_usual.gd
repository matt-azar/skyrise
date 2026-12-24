class_name CasinoLoungeUsual
extends Prop
## A place kept for a regular, upstairs and down. Once the player has mixed a drink or filled a
## plate, the same again is waiting here whenever they come back to it. It is laid only while
## nobody looks, and nobody is ever seen laying it.

const PATIENCE := 6.0 # Seconds unseen, with the player some way off.
const FAR := 4.5

@export_enum("drink", "plate") var what := "drink"

var there := false
var visits := 0

var _shown: Node3D
var _take: Interactable
var _card: Label3D
var _unseen := 0.0


func _ready() -> void:
	remember()
	_shown = pivot(Vector3.ZERO)
	rounded(Vector3(0.1, 0.055, 0.002), 0.0008, Vector3(0.17, 0.03, 0.05), "#f2ead2 r0.9 g0.1").rotation.x = -0.35
	_card = words("RESERVED", 0.015, Vector3(0.17, 0.031, 0.0525), Color("7c1e26"), "script")
	_card.rotation.x = -0.35
	_take = handle("Reserved", Vector3(0.44, 0.24, 0.3), Vector3(0.05, 0.12, 0), _use)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(func() -> void: look_in(1.0))
	add_child(timer)
	_show()


func capture() -> Variant:
	return {"there": there, "visits": visits}


func restore(state: Variant) -> void:
	there = bool(state.get("there", false))
	visits = int(state.get("visits", 0))
	_show.call_deferred() # The casino's book may come in after this.


## What the player had last, or an empty dictionary.
func usual() -> Dictionary:
	return Casino.book(self, "lounge").get(what, {})


## Lays the place if nobody has seen it for a while.
func look_in(delta: float) -> void:
	if there or usual().is_empty():
		return
	var casino := Casino.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if casino == null or player == null or player.global_position.distance_to(global_position) < FAR or casino.is_watched(global_position + Vector3.UP * 0.1):
		_unseen = 0.0
		return
	_unseen += delta
	if _unseen >= PATIENCE:
		_unseen = 0.0
		there = true
		_show()


func _use(player: Player) -> void:
	if not there:
		Captions.say(self, "\"Reserved.\" The other side says: \"for you, once we know what you like.\"" if usual().is_empty() else "\"Back in a moment.\" The ink is wet.")
		return
	there = false
	visits += 1
	var said := "The usual."
	if what == "drink":
		CasinoLoungeGlass.hand_over(player, CasinoLoungeDrink.unpack(usual().what), String(usual().name), "Exactly the way you made it. A little better." if visits > 1 else "Exactly the way you made it.")
	else:
		CasinoLoungePlate.hold(player, usual().pile)
	sound("hotel_china" if what == "plate" else "bowling_bar_set", Vector3.ZERO, -8.0)
	Captions.say(self, said)
	_show()


func _show() -> void:
	for old: Node in _shown.get_children():
		old.queue_free()
	_card.text = "THE USUAL" if there or visits > 0 else "RESERVED"
	_take.prompt = "Take the usual" if there else "Look at the card"
	if not there or usual().is_empty():
		return
	if what == "drink":
		var glass := CasinoLoungeGlass.holding(CasinoLoungeDrink.unpack(usual().what))
		_shown.add_child(glass)
	else:
		var plate := CasinoLoungePlate.new()
		_shown.add_child(plate)
		plate.set_pile(usual().pile)
	Blocks.light_from_probes(_shown)
