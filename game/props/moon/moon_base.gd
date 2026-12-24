class_name MoonBase
extends Node
## What the parts of the moon base share: gravity, daylight, the suit, the log,
## and news one part has for another. It lives in floors/moon_base/floor.tscn.

## Something happened that other parts may care about, such as "landed" {"speed"}.
signal news(what: StringName, about: Dictionary)
signal logged(id: String)
signal suited_changed(on: bool)
signal restored

const GROUP := &"moon_base"
const GRAVITY := 1.62
const HOP := 2.55 # Two meters up, and over three seconds before the feet are down again.
const LOG := "res://data/moon/log.json"
const FLOOR := "res://data/floors/moon_base.json"
const SUN_AT := Vector3(-0.9487, 0.1908, -0.2520) # As in tools/moon/terrain.py
const SUNSHINE := 3.4
## Which side of the Earth shows, as part of its map: the Atlantic, as in the telescope.
const EARTH_TURN := 0.461
const EARTH_AT := Vector3(0.10, 0.17, 0.98)
const OUT_HERE := &"outdoors" # Props outside the airlock. The building's walking test leaves them to test_moon.

## The middle of the floor, in the world.
static var middle := Vector3.ZERO

## Anything the parts want to keep. It is filled in before `restored`.
var memory: Dictionary = {}
## What the visitor has done, in order, as ids in data/moon/log.json.
var entries: Array[String] = []
var is_restored := false
var suited := false
## 1 by day, 0 at night.
var daylight := 1.0
var sun: DirectionalLight3D
var sky: ShaderMaterial

var _world: WorldEnvironment
var _was: Environment
var _hidden: Array[Node3D] = []
var _player: Player
var _rooms: Array = []
var _usual_gravity := 9.8
var _muffle: AudioEffectLowPassFilter


## The moon base a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> MoonBase:
	return node.get_tree().get_first_node_in_group(GROUP) as MoonBase if node.is_inside_tree() else null


## Writes a line in the station log, once.
static func enter(from: Node, id: String) -> void:
	var base := of(from)
	if base != null and id not in base.entries:
		base.entries.append(id)
		Facts.put("moon_" + id)
		base.logged.emit(id)


static func set_middle(at: Vector3) -> void:
	middle = at


## Puts something that stands outside in the sun. Call it after making its parts.
## Its shadow is thrown on the ground only within about 45 m.
static func outdoors(prop: Node3D, shadows := true) -> void:
	prop.add_to_group(OUT_HERE)
	for node: Node in [prop] + prop.find_children("*", "GeometryInstance3D", true, false):
		var shown := node as GeometryInstance3D
		if shown != null:
			shown.layers = City.OUTDOORS
			shown.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if not shadows:
				shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _enter_tree() -> void:
	add_to_group(GROUP)
	middle = (get_parent() as Node3D).global_position
	_rooms = Building.read_json(FLOOR).rooms
	_make_sky()
	_make_sun()
	_set_gravity(GRAVITY)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	FloorManager.when_complete(_start)
	var sight := MoonSight.new()
	sight.name = "Sight"
	sight.base = self
	add_child(sight)


func _start() -> void:
	if not is_inside_tree():
		return
	_lighten()
	if not is_restored:
		is_restored = true
		restored.emit()


func _exit_tree() -> void:
	set_suited(false)
	_weigh_down()
	_set_gravity(_usual_gravity)
	if is_instance_valid(_world) and _was != null:
		_world.environment = _was
	for node: Node3D in _hidden:
		if is_instance_valid(node):
			node.show()
	_hidden.clear()


func capture() -> Variant:
	return {"memory": memory, "entries": entries}


func restore(state: Variant) -> void:
	memory = (state.get("memory", {}) as Dictionary).duplicate(true)
	entries.assign(state.get("entries", []))
	is_restored = true
	restored.emit()


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


func player() -> Player:
	if _player == null and is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player


## The id of the room the player is in. "outside" on the Moon, empty in the elevator.
func player_place() -> String:
	var who := player()
	if who == null:
		return ""
	return place_of(who.camera.global_position)


func place_of(at: Vector3) -> String:
	var here := Vector2(at.x - middle.x, at.z - middle.z)
	if Rect2(-1.3, -1.3, 2.6, 2.6).has_point(here) and absf(at.y - middle.y) < 4.0:
		return ""
	for room: Dictionary in _rooms:
		if at.y < middle.y + 3.2 and at.y > middle.y - 0.4 and Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(here):
			return room.id
	return "outside"


func is_outside() -> bool:
	return player_place() == "outside"


## The airlock puts the suit on and takes it off. The helmet and its sounds listen to `suited_changed`.
func set_suited(on: bool) -> void:
	if on == suited:
		return
	suited = on
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	if on and bus >= 0: # There is no air to carry sound, only what comes up through the boots.
		_muffle = AudioEffectLowPassFilter.new()
		_muffle.cutoff_hz = 420.0
		AudioServer.add_bus_effect(bus, _muffle)
	elif _muffle != null and bus >= 0:
		for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == _muffle:
				AudioServer.remove_bus_effect(bus, i)
		_muffle = null
	suited_changed.emit(on)


## 1 is day and 0 is night, with only the Earth's light.
func set_daylight(amount: float) -> void:
	daylight = amount
	sun.light_energy = SUNSHINE * amount
	sun.visible = amount > 0.001
	sky.set_shader_parameter(&"moon_sun", amount)
	sky.set_shader_parameter(&"stars", lerpf(1.6, 0.35, amount))


## Moves the Earth in the sky. Everything about it is in game/props/moon/sky.gdshader.
func set_earth(at: Vector3, turn := 0.0, star_turn := 0.0) -> void:
	sky.set_shader_parameter(&"earth_at", at)
	sky.set_shader_parameter(&"earth_turn", EARTH_TURN + turn)
	sky.set_shader_parameter(&"star_turn", star_turn)


func _lighten() -> void:
	var who := player()
	if who == null:
		return
	who.gravity = GRAVITY
	who.hop = HOP
	who.grip = 5.0
	who.air_grip = 0.5


func _weigh_down() -> void:
	if is_instance_valid(_player):
		_player.gravity = Player.GRAVITY
		_player.hop = 0.0
		_player.grip = Player.ACCELERATION
		_player.air_grip = Player.ACCELERATION


## For everything loose, such as what the player puts down.
func _set_gravity(amount: float) -> void:
	var space := (get_parent() as Node3D).get_world_3d().space
	if amount == GRAVITY:
		_usual_gravity = PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY)
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, amount)


func _make_sky() -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://game/props/moon/sky.gdshader")
	sky.set_shader_parameter(&"earth_day", load("res://art/textures/moon/earth.jpg"))
	sky.set_shader_parameter(&"sun_at", SUN_AT)
	sky.set_shader_parameter(&"earth_at", EARTH_AT)
	sky.set_shader_parameter(&"earth_turn", EARTH_TURN)
	var home := get_tree().root.find_child("Sky", true, false)
	_world = home as WorldEnvironment
	if _world == null:
		return
	_was = _world.environment
	var air := _was.duplicate() as Environment
	air.sky = Sky.new()
	air.sky.sky_material = sky
	air.sky.radiance_size = Sky.RADIANCE_SIZE_32
	air.sky.process_mode = Sky.PROCESS_MODE_QUALITY # Drawn once, not every frame.
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("aab3c0")
	air.ambient_light_energy = 0.3
	air.fog_enabled = false
	_world.environment = air
	for path: NodePath in [^"City", ^"Skylight"]:
		var node := _world.get_parent().get_node_or_null(path) as Node3D
		if node != null and node.visible:
			node.hide()
			_hidden.append(node)


func _make_sun() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color("fff6e6")
	sun.light_energy = SUNSHINE
	sun.light_cull_mask = City.OUTDOORS
	sun.shadow_caster_mask = City.OUTDOORS
	sun.light_bake_mode = Light3D.BAKE_DISABLED
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_fade_start = 0.8
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 0.6
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)
	sun.look_at_from_position(SUN_AT, Vector3.ZERO)
