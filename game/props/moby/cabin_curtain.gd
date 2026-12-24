class_name MobyCabinCurtain
extends Prop
## A canvas curtain in a doorway, on wooden rings. It never stops anybody.

@export var width := 0.75
@export var height := 1.95
@export var closed := false

var _cloth: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	part(HotelParts.merge([HotelParts.turned(HotelParts.cylinder(0.024, width + 0.02, 0, height + 0.028 - (width + 0.02) / 2.0 + 0.012, 0, "moby_beam_loose"), Vector3(0, 0, 90))]), Vector3.ZERO)
	_cloth = pivot(Vector3(-width / 2.0, height + 0.02, 0))
	part(HotelParts.shared("moby_curtain %s" % width, func() -> Array: return [HotelParts.cloth(width, height - 0.06, 7, 0.024, "moby_canvas_loose")]), Vector3.ZERO, _cloth)
	_handle = handle("", Vector3(width, height, 0.07), Vector3(0, height / 2.0, 0), func(_player: Player) -> void: _draw_to(not closed, false))
	_draw_to(closed, true)


func capture() -> Variant:
	return closed


func restore(state: Variant) -> void:
	_draw_to(bool(state), true)


func _draw_to(now: bool, instant: bool) -> void:
	closed = now
	_handle.prompt = "Draw back the curtain" if now else "Draw the curtain"
	var goal := 1.0 if now else 0.2
	# Drawn back, it is only touched where it hangs.
	_handle.position.x = 0.0 if now else -width / 2.0 + 0.09
	_handle.scale.x = 1.0 if now else 0.24
	if instant:
		_cloth.scale.x = goal
		return
	sound("moby_cabin_cloth", Vector3(0, height, 0), -6.0)
	create_tween().tween_property(_cloth, "scale:x", goal, 0.5).set_trans(Tween.TRANS_SINE)
