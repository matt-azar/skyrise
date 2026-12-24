class_name MoonControl
extends Prop
## What the control room works: its lights, the dish, the solar array and the
## lamps outside, and which places on the plot have been visited. The consoles,
## the television, the radio and the telescope all ask it.
##
## It must stay the first prop of the area. Its origin is the middle of the room.

## "lights", "outside", "dish", "array" or "visited".
signal changed(what: StringName)

const GROUP := &"moon_control"
const DISH_SPEED := 9.0 # Degrees a second.
const ARRAY_SPEED := 14.0
const BEST_ARRAY := 79.0 # Facing the sun, which stands low.
const MOST_POWER := 12.4
const VISIT := 13.0 # Meters.
const LIGHT_DELAY := 1.3 # Seconds from here to the Earth.
const ROWS: Array[float] = [-3.0, 3.0]

var lights := true
var floods := false
var beacon := true
var horn := 0
## Where the dish points: compass degrees and degrees up.
var dish := Vector2(160, 14)
var dish_goal := dish
var array := 38.0
var array_goal := array
var visited: Array[String] = []

var _lamps: Array[OmniLight3D] = []
var _panels: StandardMaterial3D
var _switch: Node3D
var _use: Interactable
var _places: Dictionary = {}


static func of(node: Node) -> MoonControl:
	return node.get_tree().get_first_node_in_group(GROUP) as MoonControl if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_places = Building.read_json("res://data/moon/rocks.json").places
	_panels = StandardMaterial3D.new()
	_panels.emission_enabled = true
	_panels.emission = Color("eef5ee")
	_panels.roughness = 0.6
	for x: float in ROWS:
		_lamps.append(lamp(Vector3(x, 2.55, 0.3), Color("eaf3e8"), 0.75, 6.8))
		for z: float in [-1.7, 1.6]:
			rounded(Vector3(1.5, 0.05, 0.42), 0.02, Vector3(x, 2.885, z), "#b4b9bb r0.38 m0.75")
			var pane := box(Vector3(1.4, 0.012, 0.32), Vector3(x, 2.857, z), "#e4e6e0 r0.6")
			pane.material_override = _panels
	# By the door from the tube.
	rounded(Vector3(0.02, 0.2, 0.14), 0.008, Vector3(-5.89, 1.25, -1.95), "#e9ebe5 r0.5")
	_switch = pivot(Vector3(-5.88, 1.25, -1.95))
	box(Vector3(0.05, 0.016, 0.016), Vector3(0.025, 0, 0), "#d2571e r0.5", _switch)
	words("ROOM LIGHTS", 0.016, Vector3(-5.878, 1.325, -1.95), Color("2a2d2e"), "sign").rotation.y = PI / 2.0
	_use = handle("", Vector3(0.12, 0.28, 0.24), Vector3(-5.86, 1.25, -1.95), func(_who: Player) -> void: set_lights(not lights))
	_use.name = "LightSwitch"
	handle("Read the notice", Vector3(0.05, 0.2, 0.3), Vector3(-5.87, 1.6, -1.95), func(_who: Player) -> void:
		Captions.say(self, "\"Lights low. That means LOW, Ed. - L.B.\"")).name = "Notice"
	words("LIGHTS LOW.\nThat means LOW, Ed.\n- L.B.", 0.022, Vector3(-5.877, 1.6, -1.95), Color("25356b"), "hand").rotation.y = PI / 2.0
	box(Vector3(0.004, 0.13, 0.2), Vector3(-5.888, 1.6, -1.95), "#e8e0b8 r0.9")
	_show_lights()
	var look := Timer.new()
	look.wait_time = 0.5
	look.autostart = true
	look.timeout.connect(_look_where)
	add_child(look)


func capture() -> Variant:
	return {"lights": lights, "floods": floods, "beacon": beacon, "dish": [dish_goal.x, dish_goal.y], "array": array_goal, "visited": visited}


func restore(state: Variant) -> void:
	lights = bool(state.get("lights", true))
	floods = bool(state.get("floods", false))
	beacon = bool(state.get("beacon", true))
	var at: Array = state.get("dish", [160.0, 14.0])
	dish = Vector2(at[0], at[1])
	dish_goal = dish
	array = float(state.get("array", 38.0))
	array_goal = array
	visited.assign(state.get("visited", []))
	_show_lights()
	for what: StringName in [&"lights", &"outside", &"dish", &"array", &"visited"] as Array[StringName]:
		changed.emit(what)


func set_lights(on: bool) -> void:
	if on == lights:
		return
	lights = on
	sound("moon_control_toggle", _switch.position, -4.0)
	_show_lights()
	changed.emit(&"lights")


func set_outside(floods_on: bool, beacon_on: bool) -> void:
	floods = floods_on
	beacon = beacon_on
	changed.emit(&"outside")


func steer(to: Vector2) -> void:
	dish_goal = Vector2(wrapf(to.x, 0.0, 360.0), clampf(to.y, 5.0, 85.0))
	set_process(true)


func tilt(to: float) -> void:
	array_goal = clampf(to, 0.0, 90.0)
	set_process(true)


## How well the dish hears the Earth, from 0 to 1.
func hearing() -> float:
	return 1.0 - smoothstep(2.0, 27.0, rad_to_deg(way(dish).angle_to(earth())))


## Kilowatts from the array.
func power() -> float:
	var base := MoonBase.of(self)
	return MOST_POWER * cos(deg_to_rad(array - BEST_ARRAY)) * (base.daylight if base != null else 1.0)


## Which way the Earth is.
func earth() -> Vector3:
	var base := MoonBase.of(self)
	var at: Variant = base.sky.get_shader_parameter(&"earth_at") if base != null and base.sky != null else null
	return (at as Vector3).normalized() if at != null else MoonBase.EARTH_AT.normalized()


## The direction of a compass bearing and a height, both in degrees.
static func way(at: Vector2) -> Vector3:
	var turn := deg_to_rad(at.x)
	var up := deg_to_rad(at.y)
	return Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up))


static func bearing(to: Vector3) -> Vector2:
	return Vector2(fposmod(rad_to_deg(atan2(to.x, -to.z)), 360.0), rad_to_deg(asin(clampf(to.normalized().y, -1.0, 1.0))))


func _process(delta: float) -> void:
	var done := true
	if dish != dish_goal:
		var turn := wrapf(dish_goal.x - dish.x, -180.0, 180.0)
		dish.x = dish_goal.x if absf(turn) <= DISH_SPEED * delta else wrapf(dish.x + signf(turn) * DISH_SPEED * delta, 0.0, 360.0)
		dish.y = move_toward(dish.y, dish_goal.y, DISH_SPEED * 0.6 * delta)
		changed.emit(&"dish")
		done = false
	if array != array_goal:
		array = move_toward(array, array_goal, ARRAY_SPEED * delta)
		changed.emit(&"array")
		done = false
	if done:
		set_process(false)


func _look_where() -> void:
	var base := MoonBase.of(self)
	if base == null or not base.is_outside():
		return
	var here := base.player().global_position - MoonBase.middle
	for id: String in _places:
		if id not in visited and id != "base" and id != "porch" and Vector2(_places[id][0] - here.x, _places[id][2] - here.z).length() < VISIT:
			visited.append(id)
			changed.emit(&"visited")


func _show_lights() -> void:
	for light: OmniLight3D in _lamps:
		light.visible = lights
	_panels.albedo_color = Color("eef5ee") if lights else Color("8b918c")
	_panels.emission_energy_multiplier = 1.1 if lights else 0.0
	_switch.rotation.z = 0.5 if lights else -0.5
	_use.prompt = "Turn off the lights" if lights else "Turn on the lights"
