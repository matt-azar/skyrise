class_name MobyChapelBox
extends Prop
## The box for widows and orphans, by the door. Coins go in at the slot.

const SAYS: Array[String] = [
	"One cent, for widows and orphans.",
	"One cent more.",
	"It is heavier than you would think, on a street like this.",
	"One cent. It rings on a button.",
]

@export var slot := Vector3(0, 0.98, 0)

var given := 0


func _ready() -> void:
	remember()
	handle("Put in a cent", Vector3(0.3, 0.26, 0.24), slot - Vector3(0, 0.1, 0), func(_player: Player) -> void: give())


func give() -> void:
	var hands := Hands.carried(self)
	if hands != null and hands.id == &"moby_chapel_mitten":
		Captions.say(self, "They would rather you wore it.")
		return
	given += 1
	sound("moby_chapel_coin", slot, -6.0, randf_range(0.95, 1.05))
	var coin := cylinder(0.011, 0.002, slot + Vector3(0, 0.07, 0), "#6b4630 r0.4 m0.8")
	coin.rotation.z = PI / 2.0
	var fall := create_tween()
	fall.tween_property(coin, ^"position:y", slot.y - 0.02, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(coin.queue_free)
	Captions.say(self, SAYS[(given - 1) % SAYS.size()])


func capture() -> Variant:
	return given


func restore(state: Variant) -> void:
	given = int(state)
