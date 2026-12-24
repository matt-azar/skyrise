class_name HotelRoomCurtains
extends Prop
## Curtains to draw across a guest room's window. The origin is on the floor at
## the wall, facing the room. The rod comes from data.

const TOP := 2.7
const DROP := 2.6
const GATHERED := 0.24 # Of the full width.

@export var width := 2.3
@export var cloth := "hotel_velvet_green"
@export var drawn := false

var _sides: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	add_to_group(HotelBed.GROUP)
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * width / 2.0, TOP, 0.11))
		half.rotation.y = 0.0 if side < 0.0 else PI
		part(HotelParts.shared("curtain " + cloth, func() -> Array:
			return [HotelParts.cloth(1.0, DROP, 7, 0.028, cloth)]), Vector3.ZERO, half)
		_sides.append(half)
		_handles.append(handle("", Vector3(0.34, DROP, 0.14), Vector3.ZERO, func(_player: Player) -> void: _draw_to(not drawn)))
	_draw_to(drawn, true)


func in_the_night() -> void:
	_draw_to(not drawn, true)


func capture() -> Variant:
	return drawn


func restore(saved: Variant) -> void:
	_draw_to(bool(saved), true)


func _draw_to(now: bool, instant := false) -> void:
	drawn = now
	var to := (0.505 if now else 0.5 * GATHERED) * width
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_handles[i].prompt = "Open the curtains" if now else "Draw the curtains"
		_handles[i].position = Vector3(side * (0.2 if now else width / 2.0 - 0.14), TOP - DROP / 2.0, 0.12)
		if instant:
			_sides[i].scale.x = to
		else:
			create_tween().tween_property(_sides[i], "scale:x", to, 0.9).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("hotel_curtain", Vector3(0, TOP, 0.1), -10.0)
