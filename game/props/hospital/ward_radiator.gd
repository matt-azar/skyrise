extends Prop
## An iron radiator under a window. Its valve can be turned, and then it knocks.

var is_open := true

var _valve: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_valve = pivot(Vector3(0.62, 0.17, 0.1))
	part(HotelParts.shared("hospital_ward_valve", func() -> Array:
		return [HotelParts.cylinder(0.075, 0.018, 0, 0, 0, "#17307f r0.35"), HotelParts.box(0.09, 0.012, 0.016, 0, 0.012, 0, "#17307f r0.35", 0.005), HotelParts.cylinder(0.014, 0.06, 0, -0.05, 0, "#b58a3e r0.32 m0.85")]), Vector3.ZERO, _valve)
	_handle = handle("", Vector3(0.16, 0.14, 0.16), Vector3(0.62, 0.17, 0.1), func(_player: Player) -> void:
		_turn(not is_open)
		sound("hotel_tap_squeak", _valve.position, -14.0, 0.8)
		if is_open:
			sound("aquarium_knock", Vector3(0, 0.4, 0), -18.0))
	Hospital.listen_to(self, "loop_water_tap", "Hot water, going round the whole building and coming back.")
	Blocks.light_from_probes(self)
	_turn(true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_turn(bool(state))


func _turn(now: bool) -> void:
	is_open = now
	_handle.prompt = "Turn down the radiator" if now else "Turn up the radiator"
	create_tween().tween_property(_valve, ^"rotation:y", 0.0 if now else 2.6, 0.5).set_trans(Tween.TRANS_SINE)
