extends Prop
## The card that hangs by the door. Turning it over changes what it asks for.

const SIDES: Array[String] = ["PLEASE\nMAKE UP\nTHIS ROOM", "PLEASE\nDO NOT\nDISTURB"]

@export var room := ""
@export var side := 0

var _card: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_card = pivot(Vector3(0, -0.02, 0.035))
	part(HotelParts.shared("door_sign", func() -> Array:
		return [HotelParts.box(0.11, 0.24, 0.003, 0, -0.26, 0, "#1d2a2c r0.5"), HotelParts.box(0.1, 0.004, 0.005, 0, -0.045, 0, "hotel_gold"),
				HotelParts.box(0.1, 0.004, 0.005, 0, -0.25, 0, "hotel_gold"),
				HotelParts.tube([Vector3(-0.03, -0.02, 0), Vector3(-0.02, 0.015, 0), Vector3(0, 0.025, 0), Vector3(0.02, 0.015, 0), Vector3(0.03, -0.02, 0)], 0.002, "hotel_velvet_red")]),
			Vector3.ZERO, _card)
	for i: int in 2:
		var label := words(SIDES[i], 0.021, Vector3(0, -0.145, 0.0022 if i == 0 else -0.0022), Color("e9d9a8"), "deco", _card)
		label.rotation.y = PI * i
		label.double_sided = false
	handle("Turn the card over", Vector3(0.14, 0.3, 0.06), Vector3(0, -0.14, 0.035), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		side = 1 - side
		sound("page", Vector3.ZERO, -12.0, 1.2)
		var turn := create_tween()
		turn.tween_property(_card, "rotation:y", _card.rotation.y + PI, 0.4).set_trans(Tween.TRANS_SINE)
		turn.tween_callback(func() -> void: _busy = false)
		var hotel := Hotel.of(self)
		if hotel != null:
			hotel.tell(&"door_sign", {"room": room, "asks": ["clean", "quiet"][side]}))
	_card.rotation.y = PI * side


func capture() -> Variant:
	return side


func restore(saved: Variant) -> void:
	side = int(saved)
	_card.rotation.y = PI * side
