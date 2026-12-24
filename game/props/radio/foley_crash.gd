extends RadioFoley
## A box of everything that ever broke. Lift it and let go.

const REST := 0.3

var _box: Node3D
var _falling: Tween


func effects() -> PackedStringArray:
	return ["crash:drop"]


func _ready() -> void:
	_box = pivot(Vector3(0, REST, 0))
	for z: float in [-0.165, 0.165]:
		for row: int in 3:
			rounded(Vector3(0.52, 0.108, 0.018), 0.005, Vector3(0, 0.06 + row * 0.113, z), "wood", _box)
	for x: float in [-0.25, 0.25]:
		for row: int in 3:
			rounded(Vector3(0.018, 0.108, 0.32), 0.005, Vector3(x, 0.06 + row * 0.113, 0), "wood", _box)
	for x: float in [-0.25, 0.25]: # Corner posts and iron straps.
		for z: float in [-0.176, 0.176]:
			rounded(Vector3(0.05, 0.35, 0.014), 0.004, Vector3(x * 0.92, 0.175, z), "metal_dark", _box)
	rounded(Vector3(0.54, 0.02, 0.37), 0.006, Vector3(0, 0.355, 0), "radio_walnut", _box)
	rounded(Vector3(0.5, 0.016, 0.33), 0.006, Vector3(0, 0.008, 0), "radio_walnut", _box)
	for x: float in [-0.19, 0.19]:
		rounded(Vector3(0.04, 0.026, 0.38), 0.005, Vector3(x, 0.366, 0), "metal_dark", _box)
	for side: float in [-1.0, 1.0]: # Rope handles.
		tube([Vector3(side * 0.262, 0.25, -0.07), Vector3(side * 0.29, 0.2, -0.055), Vector3(side * 0.3, 0.18, 0), Vector3(side * 0.29, 0.2, 0.055), Vector3(side * 0.262, 0.25, 0.07)], 0.011, "#c8b48a r1", _box)
	fuse(_box)
	words("CRASH", 0.12, Vector3(0, 0.215, 0.18), Color("7c2412"), "bold", _box)
	words("EVERYTHING IN HERE IS ALREADY BROKEN", 0.017, Vector3(0, 0.125, 0.18), Color("7c2412"), "sign", _box)
	handle("Drop the crash box", Vector3(0.62, 0.5, 0.45), Vector3(0, REST + 0.2, 0), func(_player: Player) -> void:
		try_out("crash:drop"))
	add_card(Vector3(0, REST - 0.06, 0.29))


func perform(effect: String) -> void:
	super(effect)
	if _falling != null:
		_falling.kill()
	_falling = create_tween()
	_falling.tween_property(_box, "position:y", REST + 0.3, 0.16).set_trans(Tween.TRANS_SINE)
	_falling.parallel().tween_property(_box, "rotation", Vector3(0.1, 0, randf_range(-0.22, 0.22)), 0.16)
	_falling.tween_property(_box, "position:y", REST, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_falling.parallel().tween_property(_box, "rotation", Vector3(0, 0, 0.03), 0.13)
	_falling.tween_callback(sound.bind("radio_crash_box", Vector3(0, REST, 0), 4.0, randf_range(0.92, 1.06)))
	_falling.tween_property(_box, "position:y", REST + 0.035, 0.07)
	_falling.tween_property(_box, "position:y", REST, 0.07)
	_falling.parallel().tween_property(_box, "rotation", Vector3.ZERO, 0.07)
