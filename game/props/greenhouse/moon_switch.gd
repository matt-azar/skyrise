extends Prop
## The big knife switch that brings the greenhouse its night. Leaving the floor
## opens it again.

const UP := -0.62 # Radians the blades stand off the board when open.
const HINGE := Vector3(0, 1.3, 0.082)

var _garden: Garden
var _blades: Node3D
var _handle: Interactable
var _jewel: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	_garden = Garden.of(self)
	GreenhouseClimate.of(self)
	_blades = pivot(HINGE)
	for x: float in [-0.09, 0.09]:
		rounded(Vector3(0.018, 0.33, 0.034), 0.004, Vector3(x, 0.15, 0), GreenhouseParts.COPPER, _blades)
		var pin := cylinder(0.009, 0.05, Vector3(x, 0, 0), GreenhouseParts.BRASS, _blades)
		pin.rotation.z = PI / 2.0
	rounded(Vector3(0.25, 0.042, 0.03), 0.01, Vector3(0, 0.325, 0.004), GreenhouseParts.DARK_WOOD, _blades)
	var stalk := cylinder(0.009, 0.07, Vector3(0, 0.325, 0.05), GreenhouseParts.BRASS, _blades)
	stalk.rotation.x = PI / 2.0
	var grip := lathe([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.021, 0.02), Vector2(0.026, 0.06), Vector2(0.022, 0.1), Vector2(0.012, 0.115), Vector2(0, 0.118)],
			Vector3(0, 0.325, 0.078), GreenhouseParts.LABEL, _blades)
	grip.rotation.x = PI / 2.0
	GreenhouseParts.join(_blades, "moon switch").gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	GreenhouseParts.plate(self, "NIGHT", Vector2(0.26, 0.085), Vector3(0, 1.755, 0.046))
	words("ON", 0.026, Vector3(0.17, 1.57, 0.044), GreenhouseParts.LETTERS, "serif_bold")
	words("OFF", 0.026, Vector3(0.17, 1.44, 0.044), Color(GreenhouseParts.LETTERS, 0.6), "serif_bold")
	# A blue jewel that burns while it is night.
	var ring := cylinder(0.022, 0.014, Vector3(-0.17, 1.51, 0.045), GreenhouseParts.BRASS)
	ring.rotation.x = PI / 2.0
	var jewel := ball(0.0165, Vector3(-0.17, 1.51, 0.052), "#26406e r0.12")
	_jewel = Blocks.paint("#26406e r0.12").duplicate() as StandardMaterial3D
	_jewel.emission_enabled = true
	_jewel.emission = GreenhouseParts.MOON
	_jewel.emission_energy_multiplier = 0.0
	jewel.material_override = _jewel
	_handle = handle("", Vector3(0.44, 0.5, 0.34), Vector3(0, 1.44, 0.2), func(_player: Player) -> void:
		_garden.put(&"night", not _garden.value(&"night", false))
		fact("night"))
	_garden.changed.connect(func(key: StringName) -> void:
		if key == &"night":
			_throw(0.42))
	_throw(0.0)


func _throw(seconds: float) -> void:
	var night := bool(_garden.value(&"night", false))
	_handle.prompt = "Bring back the day" if night else "Bring the night"
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0:
		_blades.rotation.x = 0.0 if night else -UP
		_jewel.emission_energy_multiplier = 3.0 if night else 0.0
		return
	sound("greenhouse_knife_switch", HINGE, -2.0, 1.0 if night else 0.88)
	_tween = create_tween()
	_tween.tween_property(_blades, ^"rotation:x", 0.0 if night else -UP, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if night else Tween.EASE_OUT)
	_tween.tween_property(_jewel, ^"emission_energy_multiplier", 3.0 if night else 0.0, 0.3)
