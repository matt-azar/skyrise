extends Prop
## A cord that rings for the maid. The origin is where it leaves the wall.

const LONG := 1.15

@export var room := ""

var _cord: Node3D
var _busy := false


func _ready() -> void:
	_cord = pivot(Vector3(0, 0, 0.05))
	part(HotelParts.shared("bell_cord", func() -> Array:
		return [HotelParts.cylinder(0.016, LONG, 0, -LONG, 0, "hotel_velvet_red"),
				HotelParts.lathe([Vector2(0.004, 0.09), Vector2(0.02, 0.075), Vector2(0.014, 0.05), Vector2(0.026, 0.0), Vector2(0, 0)], 0, -LONG - 0.07, 0, "hotel_gold")]),
			Vector3.ZERO, _cord)
	handle("Ring for the maid", Vector3(0.16, 0.6, 0.12), Vector3(0, -LONG + 0.18, 0.06), _on_pulled)


func _on_pulled(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var pull := create_tween()
	pull.tween_property(_cord, "position:y", -0.09, 0.16)
	pull.tween_callback(sound.bind("hotel_bell_far", Vector3(0, 0, 0.1), -8.0))
	pull.tween_property(_cord, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Captions.say(self, "A small bell rings, somewhere below.")
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(&"call", {"from": room, "to": "desk"})
	await get_tree().create_timer(2.5, false).timeout
	_busy = false
