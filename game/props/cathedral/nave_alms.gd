extends Prop
## The alms box by the west doors.

const SAID: Array[String] = [
	"A long way down for so small a box.",
	"That one landed on something soft. Buttons, probably.",
	"Thank you. That is about a fifth of a candle.",
	"The box says nothing, in a grateful way.",
	"Five of those and Tolliver buys the good matches.",
]

var given := 0


func _ready() -> void:
	remember()
	handle("Put in a coin", Vector3(0.34, 0.24, 0.30), Vector3(0, 1.08, 0), func(_player: Player) -> void:
		var coin := cylinder(0.012, 0.0018, Vector3(0, 1.20, 0), "#b9905a r0.3 m0.9")
		coin.rotation = Vector3(PI / 2.0, 0, 0)
		var fall := create_tween()
		fall.tween_property(coin, ^"position:y", 1.09, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(coin.queue_free)
		sound("cathedral_nave_coin", Vector3(0, 1.0, 0), -4.0, randf_range(0.93, 1.08))
		Captions.say(self, SAID[given % SAID.size()], 3.0)
		given += 1)
	handle("Try the lock", Vector3(0.10, 0.12, 0.06), Vector3(0, 0.90, 0.14), func(_player: Player) -> void:
		sound("cathedral_nave_latch", Vector3(0, 0.9, 0.1), -10.0, 1.3)
		Captions.say(self, "Three locks, three keys, three keepers. Two have gone home.", 3.0))


func capture() -> Variant:
	return given


func restore(state: Variant) -> void:
	given = int(state)
