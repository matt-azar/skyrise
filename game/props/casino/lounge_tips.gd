extends Prop
## The tip jar at the foot of the stage. A chip in it gets a flourish from whoever is not there.

var tips := 3

var _pile: Node3D


func _ready() -> void:
	remember()
	_pile = pivot(Vector3(0, 0.012, 0))
	handle("Tip the trio a chip", Vector3(0.18, 0.24, 0.18), Vector3(0, 0.12, 0), _tip)
	_show()


func capture() -> Variant:
	return {"tips": tips}


func restore(state: Variant) -> void:
	tips = int(state.get("tips", tips))
	_show()


func _tip(_player: Player) -> void:
	if Casino.chips(self) < 1:
		Captions.say(self, "Your pockets are empty. They play for that too.")
		return
	Casino.pay(self, -1)
	tips += 1
	sound("hotel_chips", Vector3(0, 0.1, 0), -4.0, 1.3)
	_show()
	var band := get_parent().get_node_or_null(^"LoungeBandBox") as CasinoLoungeBand
	if band != null and not band.is_playing():
		band.play_tune(band.at)
		return
	var vibes := get_parent().get_node_or_null(^"LoungeVibes") as LiveInstrument
	if vibes != null:
		var notes: Array[int] = [77, 81, 84, 89]
		for i: int in notes.size():
			get_tree().create_timer(0.35 + i * 0.09, false).timeout.connect(vibes.play.bind([notes[i], 0.4], -1))
	Captions.say(self, ["Four notes, just for you.", "The vibraphone takes a bow.", "Much obliged, says the vibraphone."][tips % 3])


func _show() -> void:
	for old: Node in _pile.get_children():
		old.queue_free()
	var paints: Array[String] = ["#b8352b r0.5", "#ecdcb6 r0.5", "#2fa39b r0.5", "#1b2340 r0.5"]
	for i: int in mini(tips, 22):
		var chip := cylinder(0.0185, 0.0035, Vector3(cos(i * 2.4) * 0.024, 0.004 + (i / 3) * 0.0085, sin(i * 2.4) * 0.024), paints[i % 4], _pile)
		chip.rotation = Vector3(0.35 * sin(i * 1.7), 0, 0.35 * cos(i * 2.9))
	Blocks.light_from_probes(_pile)
