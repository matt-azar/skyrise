class_name GymRingLights
extends GymRingProp
## The studio's four drum lamps. The dimmer by the door sets them, sunrise mode
## brings them up from deep orange over a minute and a half, and the breathing
## class lets them swell.
##
## The origin is on the floor in the middle of the room.

const GROUP := &"gym_ring_studio_lights"
const SUNRISE := 90.0
const HEIGHT := 3.75
const FULL := 1.7
const DAY := Color("fff0d8")

@export var spread := Vector2(1.75, 2.1)

var level := 0.75
var rising := false

var _shown := -1.0
var _breath := 1.0
var _sun := 0.0
var _lamps: Array[OmniLight3D] = []
var _glass: StandardMaterial3D


## The lamps of the floor `from` is on, or null.
static func of(from: Node) -> Node: # Naming this class here makes Godot leak scripts at exit.
	return from.get_tree().get_first_node_in_group(GROUP)


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color("f1ece0")
	_glass.roughness = 0.5
	_glass.emission_enabled = true
	for x: float in [-spread.x, spread.x]:
		for z: float in [-spread.y, spread.y]:
			var at := Vector3(x, HEIGHT, z)
			part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.2), Vector2(0.29, -0.2), Vector2(0.31, -0.18), Vector2(0.31, -0.03)]), _glass, 32), at)
			lathe([Vector2(0.318, -0.035), Vector2(0.322, -0.03), Vector2(0.322, 0)] as Array[Vector2], at, "chrome")
			_lamps.append(lamp(at - Vector3(0, 0.42, 0), DAY, FULL, 5.4))
	set_process(true)


func capture() -> Variant:
	return level


func restore(state: Variant) -> void:
	level = float(state)
	set_process(true)


func set_level(to: float) -> void:
	level = to
	rising = false
	set_process(true)


func sunrise() -> void:
	rising = true
	_sun = 0.0
	set_process(true)


## 1 is as the dimmer says. Less is darker, for now.
func breathe(amount: float) -> void:
	_breath = amount
	set_process(true)


func _process(delta: float) -> void:
	var goal := level * _breath
	var tint := DAY
	if rising:
		_sun += delta / SUNRISE
		if _sun >= 1.0:
			rising = false
			level = 1.0
		var up := clampf(_sun, 0.0, 1.0)
		goal = lerpf(0.03, 1.0, up * up * (3.0 - 2.0 * up)) * _breath
		tint = Color("d8401c").lerp(Color("ff9d4a"), clampf(up * 2.2, 0.0, 1.0)).lerp(DAY, clampf(up * 2.0 - 1.0, 0.0, 1.0))
	_shown = goal if _shown < 0.0 else lerpf(_shown, goal, 1.0 - exp(-3.0 * delta))
	_glass.emission = tint
	_glass.emission_energy_multiplier = 0.03 + _shown * 1.1
	for each: OmniLight3D in _lamps:
		each.light_color = tint
		each.light_energy = _shown * FULL
		each.visible = _shown > 0.004
	if not rising and absf(_shown - goal) < 0.001:
		set_process(false)
