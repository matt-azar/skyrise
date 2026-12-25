class_name RestStop
extends Prop
## Exit 72: the night around it, the road that comes back, and what its props
## share. Stands at the floor's origin, so positions here are the floor's own.
##
## The night is fog and very little sky light, on a copy of the game's own
## settings. Out on the road the fog closes in until every few meters of road
## look the same. There the player is carried back a stretch, a few times, and
## then from one end of the floor to the other.

signal changed(key: StringName)

const GROUP := &"reststop"
const HOME := "res://game/props/reststop/"
const DAY_AMBIENT := 0.8
const NIGHT_AMBIENT := 0.06
const FOG := 0.021
const LOST_FOG := 0.75
const NIGHT_COLOR := Color(0.078, 0.095, 0.118) # As seen, not as light.
const LOST_COLOR := Color(0.25, 0.28, 0.31)
const ROAD := 9.8 # z where it starts.
const CLEAR := 9.0 # Within this far of the middle the road is only a road.
const GONE := 13.6 # Beyond this there is nothing but road.
const TURN := 18.0 # Where the player is carried.
const STRETCH := 4.0 # The road repeats this often.
const STRETCHES := 6 # Of nothing, between one visit and the next.
const LAMPS: Array[Dictionary] = [
	{"id": "canopy", "at": Vector3(1, 4.22, 5.2), "across": Vector3(5.0, 0, 0), "up": Vector3(0, 0, 0.17), "color": Color(2.5, 2.7, 2.8)},
	{"id": "canopy", "at": Vector3(1, 4.22, 7.4), "across": Vector3(5.0, 0, 0), "up": Vector3(0, 0, 0.17), "color": Color(2.5, 2.7, 2.8)},
	{"id": "motel", "at": Vector3(-8.0, 5.9, 8.9), "across": Vector3(-0.56, 0, -0.95), "up": Vector3(0, 0.75, 0), "color": Color(0.1, 1.1, 1.05)},
	{"id": "vacancy", "at": Vector3(-8.0, 3.85, 8.9), "across": Vector3(-0.42, 0, -0.71), "up": Vector3(0, 0.18, 0), "color": Color(1.9, 0.42, 0.1)},
	{"id": "store", "at": Vector3(14.6, 1.5, 3.1), "across": Vector3(4.6, 0, 0), "up": Vector3(0, 1.1, 0), "color": Color(0.5, 0.58, 0.6)},
	{"id": "sodium", "at": Vector3(-14.5, 5.0, 8.3), "across": Vector3(0.3, 0, 0), "up": Vector3(0, 0, 0.16), "color": Color(6.0, 2.6, 0.5)},
	{"id": "booth", "at": Vector3(16.92, 1.4, 6.0), "across": Vector3(0, 0, 0.45), "up": Vector3(0, 0.95, 0), "color": Color(0.5, 0.62, 0.62)},
	{"id": "laundry", "at": Vector3(-4.8, 1.5, 1.4), "across": Vector3(1.7, 0, 0), "up": Vector3(0, 0.9, 0), "color": Color(0.42, 0.5, 0.5)},
	{"id": "office", "at": Vector3(6.0, 1.6, 1.4), "across": Vector3(1.0, 0, 0), "up": Vector3(0, 0.6, 0), "color": Color(0.7, 0.45, 0.2)},
	{"id": "headlights", "at": Vector3(6.3, 0.65, 8.6), "across": Vector3(0, 0, 0.75), "up": Vector3(0, 0.08, 0), "color": Color(0, 0, 0)},
]

## What the player has done here: signs, tanks, keys, words written.
var memory: Dictionary = {}
var lost := 0.0 # How deep in the fog the player is.
var laps := 0 # Times round the road.

var _left := STRETCHES
var _sky: WorldEnvironment
var _day: Environment
var _night: Environment
var _elevator: Elevator
var _ground: ShaderMaterial
var _halo: ShaderMaterial
var _dark: ShaderMaterial
var _shown := -1.0
var _off: Dictionary[String, bool] = {}


static func of(node: Node) -> RestStop:
	return node.get_tree().get_first_node_in_group(GROUP) as RestStop


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_ground = Blocks.material("reststop_asphalt") as ShaderMaterial
	_halo = halo_material(false)
	_dark = Blocks.material("reststop_night") as ShaderMaterial
	_dark.set_shader_parameter(&"ground", global_position.y)
	_show_lamps()
	FloorManager.when_complete(_find_sky)


func capture() -> Variant:
	return {"memory": memory, "laps": laps}


func restore(state: Variant) -> void:
	memory = ((state as Dictionary).get("memory", {}) as Dictionary).duplicate(true)
	laps = int((state as Dictionary).get("laps", 0))
	for key: String in memory:
		changed.emit(StringName(key))


func value(key: StringName, otherwise: Variant = null) -> Variant:
	return memory.get(String(key), otherwise)


func put(key: StringName, now: Variant) -> void:
	memory[String(key)] = now
	changed.emit(key)


# --- Quarters


func quarters() -> int:
	return int(value(&"quarters", 0))


func give_quarters(count: int) -> void:
	put(&"quarters", quarters() + count)


## Takes one quarter, or says there is none.
func pay(at: Node3D) -> bool:
	if quarters() < 1:
		Captions.say(at, "This takes a quarter. There is a dish of them in the store.")
		return false
	put(&"quarters", quarters() - 1)
	Sounds.play(at, "reststop_coin", Vector3.ZERO, -8.0, randf_range(0.96, 1.04))
	return true


func purse() -> String:
	var count := quarters()
	return "You have no quarters." if count == 0 else ("You have 1 quarter." if count == 1 else "You have %d quarters." % count)


# --- Light in the air


static func halo_material(beam: bool) -> ShaderMaterial:
	return load(HOME + ("beam.tres" if beam else "halo.tres")) as ShaderMaterial


## A soft glow around a lamp.
static func add_halo(parent: Node3D, at: Vector3, size: float, color: Color) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = halo_material(false)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = size
	node.set_instance_shader_parameter(&"tint", color)
	parent.add_child(node)
	return node


## Says whether one of LAMPS burns, so the wet ground stops showing it.
func light(id: String, on: bool) -> void:
	_off[id] = not on
	_show_lamps()


func _show_lamps() -> void:
	var places := PackedVector3Array()
	var across := PackedVector3Array()
	var up := PackedVector3Array()
	var colors := PackedVector3Array()
	for lamp_: Dictionary in LAMPS:
		places.append(lamp_.at)
		across.append(lamp_.across)
		up.append(lamp_.up)
		var color: Color = lamp_.color
		if lamp_.id == "headlights" and not _off.get("headlights", true):
			color = Color(1.6, 1.4, 1.0)
		if _off.get(lamp_.id, false):
			color = Color.BLACK
		colors.append(Vector3(color.r, color.g, color.b))
	_ground.set_shader_parameter(&"lamp_at", places)
	_ground.set_shader_parameter(&"lamp_across", across)
	_ground.set_shader_parameter(&"lamp_up", up)
	_ground.set_shader_parameter(&"lamp_color", colors)


# --- The night


func _find_sky() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_sky = node as WorldEnvironment
		break
	for node: Node in get_tree().root.find_children("*", "Elevator", true, false):
		_elevator = node as Elevator
		break
	if _sky == null or _sky.environment == null:
		return
	_day = _sky.environment
	_night = _day.duplicate() as Environment
	_night.glow_enabled = true
	_night.glow_intensity = 0.55
	_night.glow_strength = 0.9
	_night.glow_bloom = 0.0
	_night.glow_hdr_threshold = 1.0
	_sky.environment = _night
	_process(0.0)


func _process(_delta: float) -> void:
	if _night == null:
		return
	if _sky.environment != _night: # Pictures are taken with a copy.
		_night = _sky.environment
	# In the elevator the building's own light comes back as the doors close.
	var here := _elevator.openness() if _elevator != null and _elevator.passenger_in_cab() else 1.0
	var eye := get_viewport().get_camera_3d()
	lost = _depth(to_local(eye.global_position)) if eye != null else 0.0
	var color := NIGHT_COLOR.srgb_to_linear().lerp(LOST_COLOR.srgb_to_linear(), lost)
	_night.ambient_light_energy = lerpf(DAY_AMBIENT, NIGHT_AMBIENT, here)
	_night.fog_light_color = _day.fog_light_color.lerp(color.linear_to_srgb(), here)
	_night.fog_density = lerpf(_day.fog_density, lerpf(FOG, LOST_FOG, lost * lost), here)
	_night.glow_intensity = 0.55 * here
	if absf(lost - _shown) > 0.001:
		_shown = lost
		_dark.set_shader_parameter(&"fog", color.linear_to_srgb())
		_dark.set_shader_parameter(&"lost", lost)
		_ground.set_shader_parameter(&"lost", lost)
		_ground.set_shader_parameter(&"shine", 1.0 - lost)
		_halo.set_shader_parameter(&"strength", 1.0 - lost)
		halo_material(true).set_shader_parameter(&"strength", 1.0 - lost)


## How far gone somebody standing here is, from 0 to 1.
func _depth(at: Vector3) -> float:
	if at.y > 3.0:
		return 0.0
	return smoothstep(CLEAR, GONE, absf(at.x)) * smoothstep(ROAD - 1.2, ROAD + 0.6, at.z)


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	if at.z < ROAD + 0.2 or at.y > 2.0:
		return
	if absf(at.x) < CLEAR:
		_left = STRETCHES
	elif absf(at.x) > TURN and signf(player.velocity.x) == signf(at.x):
		if _left > 0:
			_left -= 1
			player.carry(global_basis.x * -signf(at.x) * STRETCH)
		else:
			_left = 0
			player.carry(global_basis.x * -signf(at.x) * TURN * 2.0)
			laps += 1
			fact("reststop_lap")
			changed.emit(&"laps")


func _exit_tree() -> void:
	if _sky != null and is_instance_valid(_sky) and _sky.environment == _night:
		_sky.environment = _day
	_night = null
	# The materials are shared with whoever loads the floor next.
	_ground.set_shader_parameter(&"lost", 0.0)
	_dark.set_shader_parameter(&"lost", 0.0)
	_dark.set_shader_parameter(&"fog", NIGHT_COLOR)
