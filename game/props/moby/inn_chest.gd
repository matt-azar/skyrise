extends Prop
## A sailor's open chest: the lid lifts, and what he kept is inside.

const HIGH := 0.40
const OPENED := 1.6 # Just past upright, so that the lid clears the wall behind it.

@export var line := "Two shirts, a book, a bottle, and a whale cut into the lid."

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, HIGH, -0.24))
	part(HotelParts.shared("moby_inn_lid", func() -> Array:
		return [HotelParts.box(0.98, 0.045, 0.52, 0, 0, 0.24, "#5a4028 r0.7", 0.008), HotelParts.box(0.05, 0.052, 0.525, -0.34, -0.002, 0.24, MobyInnParts.IRON), HotelParts.box(0.05, 0.052, 0.525, 0.34, -0.002, 0.24, MobyInnParts.IRON)]), Vector3.ZERO, _lid)
	MobyInnParts.panel(self, Vector2(0.42, 0.21), Vector3(0, -0.004, 0.25), MobyInnParts.engraved(2), _lid).rotation.x = PI / 2.0
	_handle = handle("", Vector3(1.0, 0.16, 0.54), Vector3(0, 0.36, 0.02), func(_player: Player) -> void:
		_swing(not is_open)
		sound("moby_inn_creak_1" if is_open else "moby_inn_log", Vector3(0, HIGH, 0), -10.0)
		if is_open:
			Captions.say(self, line))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the chest" if now else "Open the chest"
	var turn := -OPENED if now else 0.0
	if instant:
		_lid.rotation.x = turn
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", turn, 0.8)
