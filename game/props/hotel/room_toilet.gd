extends Prop
## A toilet with a high tank and a chain. The tank and its pipe come from data.

var lid_up := false

var _lid: Node3D
var _seat: Seat
var _lift: Interactable
var _water: MeshInstance3D
var _chain: Node3D
var _busy := false


func _ready() -> void:
	remember()
	part(HotelParts.shared("toilet_bowl", func() -> Array:
		var oval := Vector2(0.8, 1.0)
		return [HotelParts.lathe([Vector2(0.15, 0), Vector2(0.14, 0.04), Vector2(0.1, 0.1), Vector2(0.11, 0.2), Vector2(0.2, 0.32), Vector2(0.235, 0.38), Vector2(0.23, 0.395),
				Vector2(0.18, 0.39), Vector2(0.15, 0.3), Vector2(0.08, 0.2), Vector2(0, 0.19)], 0, 0, 0.06, "hotel_china", oval),
				HotelParts.lathe([Vector2(0.17, 0.396), Vector2(0.235, 0.396), Vector2(0.235, 0.412), Vector2(0.17, 0.412), Vector2(0.17, 0.396)], 0, 0, 0.06, "hotel_walnut", oval),
				HotelParts.box(0.16, 0.3, 0.16, 0, 0.08, -0.2, "hotel_china", 0.05)]), Vector3.ZERO)
	_water = part(HotelParts.shared("toilet_water", func() -> Array:
		return [HotelParts.lathe([Vector2(0.115, 0), Vector2(0, 0.001)], 0, 0, 0, "#8fb4b4 r0.04", Vector2(0.8, 1))]), Vector3(0, 0.25, 0.06))
	_lid = pivot(Vector3(0, 0.414, -0.17))
	part(HotelParts.shared("toilet_lid", func() -> Array:
		return [HotelParts.lathe([Vector2(0.0, 0), Vector2(0.236, 0), Vector2(0.24, 0.01), Vector2(0.23, 0.02), Vector2(0, 0.024)], 0, 0, 0.23, "hotel_walnut", Vector2(0.8, 1))]), Vector3.ZERO, _lid)
	_chain = pivot(Vector3(0.17, 1.78, -0.2))
	part(HotelParts.shared("toilet_chain", func() -> Array:
		return [HotelParts.cylinder(0.006, 0.72, 0, -0.72, 0, "hotel_brass"),
				HotelParts.lathe([Vector2(0.004, 0.1), Vector2(0.016, 0.08), Vector2(0.011, 0.04), Vector2(0.017, 0), Vector2(0, 0)], 0, -0.82, 0, "hotel_china")]), Vector3.ZERO, _chain)
	handle("Pull the chain", Vector3(0.14, 0.4, 0.14), Vector3(0.17, 1.12, -0.18), _on_flush)
	_lift = handle("", Vector3(0.36, 0.05, 0.16), Vector3(0, 0.43, 0.23), func(_player: Player) -> void:
		_raise(not lid_up)
		sound("click", Vector3(0, 0.4, 0), -8.0, 0.5))
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.position = Vector3(0, 0.44, 0.02)
	_seat.size = Vector3(0.4, 0.75, 0.46)
	add_child(_seat)
	_raise(false, true)


func capture() -> Variant:
	return lid_up


func restore(saved: Variant) -> void:
	_raise(bool(saved), true)


func _raise(now: bool, instant := false) -> void:
	lid_up = now
	_lift.prompt = "Close the lid" if now else "Lift the lid"
	var angle := deg_to_rad(-97.0) if now else 0.0
	if instant:
		_lid.rotation.x = angle
	else:
		create_tween().tween_property(_lid, "rotation:x", angle, 0.4).set_trans(Tween.TRANS_SINE)


func _on_flush(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var pull := create_tween()
	pull.tween_property(_chain, "position:y", 1.7, 0.15)
	pull.tween_property(_chain, "position:y", 1.78, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound("hotel_flush", Vector3(0, 0.6, 0), -5.0)
	var swirl := create_tween()
	swirl.tween_property(_water, "position:y", 0.31, 0.8).set_delay(0.4)
	swirl.tween_property(_water, "position:y", 0.2, 1.6)
	swirl.tween_property(_water, "position:y", 0.25, 3.5)
	await swirl.finished
	_busy = false
