extends Prop
## Dr. Hale's instrument case. The lid lifts and the tray comes out. What he kept in it
## says what kind of doctor he was. The fork still sounds an A.

const THINGS: Array[Array] = [
	["Strike the tuning fork", Vector3(-0.15, 0.93, 0.03), Vector3(0.05, 0.07, 0.2), "hospital_theater_fork", "It hums an A, for a long time. For testing ears, and for ending arguments with the choir."],
	["Look at the spoon", Vector3(-0.06, 0.93, 0.03), Vector3(0.05, 0.07, 0.2), "clink", "A teaspoon. \"The first instrument,\" says the lid. \"Soup, then science.\""],
	["Look at the lens", Vector3(0.05, 0.93, 0.03), Vector3(0.09, 0.07, 0.12), "clink", "A pocket lens. Everything in the case is very clean, very close up."],
	["Look at the small hammer", Vector3(0.15, 0.93, 0.03), Vector3(0.07, 0.07, 0.2), "clink", "A small hammer, for knees. Also toffee."],
]

var is_open := false
var is_tray_out := false

var _lid: Node3D
var _tray: Node3D
var _latch: Interactable
var _ring: Interactable
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.915, -0.135))
	rounded(Vector3(0.48, 0.045, 0.27), 0.006, Vector3(0, 0.022, 0.135), "#4a1e10 r0.2", _lid)
	box(Vector3(0.44, 0.003, 0.23), Vector3(0, -0.001, 0.135), "#3a1430 r0.95", _lid)
	box(Vector3(0.09, 0.003, 0.05), Vector3(0, 0.0455, 0.135), "#b58a3e r0.25 m0.9", _lid)
	var mark := words("J. H.", 0.028, Vector3(0, 0.0475, 0.135), Color("3a2408"), "serif_bold", _lid)
	mark.rotation.x = -PI / 2.0
	var motto := words("Soup, then science.", 0.026, Vector3(0, -0.003, 0.135), Color("d8b060"), "serif_italic", _lid)
	motto.rotation.x = PI / 2.0
	_tray = pivot(Vector3(0, 0.905, 0))
	box(Vector3(0.44, 0.012, 0.23), Vector3.ZERO, "#5a2048 r0.95", _tray)
	var steel := "#c8c4bc r0.18 m0.95"
	for side: float in [-1.0, 1.0]: # The fork
		rounded(Vector3(0.005, 0.005, 0.09), 0.002, Vector3(-0.15 + side * 0.009, 0.01, -0.03), steel, _tray)
	rounded(Vector3(0.023, 0.005, 0.006), 0.002, Vector3(-0.15, 0.01, 0.016), steel, _tray)
	rounded(Vector3(0.006, 0.006, 0.06), 0.002, Vector3(-0.15, 0.01, 0.046), steel, _tray)
	rounded(Vector3(0.007, 0.004, 0.11), 0.002, Vector3(-0.06, 0.009, 0.03), steel, _tray)
	part(Shapes.sphere(Vector3(0.03, 0.01, 0.045), Blocks.material(steel)), Vector3(-0.06, 0.01, -0.045), _tray)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.036, 0.003), Vector2(0.03, 0.007)]), Blocks.material("#b58a3e r0.25 m0.9")), Vector3(0.05, 0.007, -0.01), _tray)
	cylinder(0.03, 0.004, Vector3(0.05, 0.01, -0.01), "#c8d8e0 r0.03 a0.35", _tray)
	rounded(Vector3(0.008, 0.008, 0.06), 0.003, Vector3(0.05, 0.01, 0.055), "#2a1710 r0.3", _tray)
	rounded(Vector3(0.01, 0.008, 0.15), 0.003, Vector3(0.15, 0.011, 0.02), "#2a1710 r0.3", _tray)
	cylinder(0.009, 0.05, Vector3(0.15, 0.014, -0.06), steel, _tray).rotation.z = PI / 2.0
	_ring = handle("", Vector3(0.48, 0.09, 0.06), Vector3(0, 0.87, 0.15), func(_by: Player) -> void: _lift(not is_tray_out))
	_latch = handle("", Vector3(0.5, 0.08, 0.29), Vector3(0, 0.03, 0.14), func(_by: Player) -> void: _swing(not is_open), _lid)
	for thing: Array in THINGS:
		var place: Vector3 = thing[1]
		_handles.append(handle(String(thing[0]), thing[2], place - _tray.position, func(_by: Player) -> void:
			sound(String(thing[3]), place, -8.0 if thing[3] != "clink" else -18.0)
			Captions.say(self, String(thing[4])), _tray))
	_show(true)


func _swing(now: bool) -> void:
	is_open = now
	if not now:
		is_tray_out = false
	sound("hotel_case", Vector3(0, 0.9, 0), -12.0, 1.2)
	_show()


func _lift(now: bool) -> void:
	is_tray_out = now
	sound("hospital_theater_leaf", Vector3(0, 0.9, 0), -12.0)
	if now:
		Captions.say(self, "Under the tray: forty-one lecture programs, tied with a ribbon, and one toffee.")
	_show()


func _show(instant := false) -> void:
	_latch.prompt = "Close the instrument case" if is_open else "Open Dr. Hale's instrument case"
	_ring.prompt = "Put back the tray" if is_tray_out else "Lift out the tray"
	_ring.collision_layer = Interactable.LAYER if is_open else 0
	for one: Interactable in _handles:
		one.collision_layer = Interactable.LAYER if is_open else 0
	var turn := -1.85 if is_open else 0.0
	var up := Vector3(0, 0.99, 0.05) if is_tray_out else Vector3(0, 0.905, 0)
	if instant:
		_lid.rotation.x = turn
		_tray.position = up
		return
	create_tween().tween_property(_lid, ^"rotation:x", turn, 0.5).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_tray, ^"position", up, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return [is_open, is_tray_out]


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == 2:
		is_open = bool(state[0])
		is_tray_out = bool(state[1])
		_show(true)
