extends Prop
## The card that hangs beside a guest room's door: one side asks for quiet, the
## other for the maid. Turning it is easy. Some of them turn back.

@export var room := ""

## Rooms that want one side whatever anybody does.
const WISHES: Dictionary[String, bool] = {"2405": true, "2404": true, "2406": false, "2506": true, "2505": true}

var quiet := true

var _card: Node3D


func _ready() -> void:
	remember()
	quiet = WISHES.get(room, room.hash() % 3 != 0)
	_card = pivot(Vector3(0, 0.142, 0.032))
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3.ZERO, _card)
		face.rotation.y = 0.0 if side > 0.0 else PI
		var paint := "#5a1420 r0.6" if side > 0.0 else "#1f4034 r0.6"
		rounded(Vector3(0.085, 0.2, 0.002), 0.001, Vector3(0, -0.12, 0.0011), paint, face)
		lathe([Vector2(0.016, 0), Vector2(0.021, 0), Vector2(0.021, 0.002), Vector2(0.016, 0.002)], Vector3(0, -0.012, 0.0), paint, face).rotation.x = PI / 2.0
		for y: float in [-0.028, -0.212]:
			box(Vector3(0.075, 0.0015, 0.001), Vector3(0, y, 0.0025), "hotel_gold", face)
		var text := words("PLEASE\nDO NOT\nWAKE" if room == "2513" else "DO NOT\nDISTURB" if side > 0.0 else "PLEASE\nMAKE UP\nROOM", 0.019, Vector3(0, -0.12, 0.0028), Color(0.95, 0.85, 0.6), "deco", face)
		text.double_sided = false
		text.line_spacing = 6.0
	handle("Turn the sign over", Vector3(0.12, 0.26, 0.05), Vector3(0, 0.02, 0.04), func(_player: Player) -> void: turn(not quiet))
	_card.rotation.y = 0.0 if quiet else PI
	if WISHES.has(room):
		HotelBehindBack.whenever(self, 6.0, Vector3(0, 0, 0.05), func() -> void:
			if quiet != WISHES[room]:
				quiet = WISHES[room]
				_card.rotation.y = 0.0 if quiet else PI)


func capture() -> Variant:
	return quiet


func restore(state: Variant) -> void:
	quiet = bool(state)
	_card.rotation.y = 0.0 if quiet else PI


func turn(to_quiet: bool) -> void:
	quiet = to_quiet
	sound("page", Vector3(0, 0, 0.05), -14.0, 1.3)
	create_tween().tween_property(_card, "rotation:y", 0.0 if quiet else PI, 0.35).set_trans(Tween.TRANS_SINE)
