class_name MobyDeepSea
extends Prop
## The sea on level 53: the bed, the cliffs, the dark past the walls, weeds, snow, sound, and the air that turns to water as the
## player comes down. Its origin is the plan's.

const GROUP := &"moby_deep_sea"
const HEIGHT := 5.6
const WEST_EAST := 19.83 # Just inside the outer walls
const SOUTH := 14.83
const STEPS := 8
const NO_WINDOWS := 3.4 # Below this nothing outside the tower can be seen from anywhere
const KEEL := 9.4 # The line of it, on the plan
const WATER := Color(0.056, 0.132, 0.165) # As far off as anyone can see
const THICK := 0.13 # As in deep_water.gdshaderinc
const RING_SPEED := 4.5
const EASE := 2.2
const SQUID_AFTER := 100.0 # Seconds down here before it may show itself
const SQUID_SECONDS := 26.0
const SURFACE := 5.62 # In the stairwell, just above the ceiling
const HATCH := Rect2(8.15, -4.9, 1.9, 6.2) # The stairs' hole in the ceiling
const DIVE_TOP := 3.55 # The highest a diver's feet can go, where the ship isn't over them
const NEAR_RACK := 4.5 # Metres from a rack within which a dress put on in a dry room stays on
const PORCH := Rect2(-2.05, 1.0, 4.1, 2.05) # The dry room outside the elevator
const DRY: Array[Rect2] = [Rect2(-2.05, 1.3, 4.1, 3.6), Rect2(-15.3, 1.3, 2.6, 1.9), Rect2(14.2, -5.0, 2.6, 1.9)] # That and the locks
const KELP: Array[Vector3] = [ # Where it grows, and how much
	Vector3(-19.0, 0, 4.4), Vector3(-19.2, 0, 13.6), Vector3(-16.0, 0, 14.3), Vector3(-11.6, 0, 14.2), Vector3(-9.6, 0, 1.95), Vector3(-6.7, 0, 1.95),
	Vector3(6.9, 0, 2.1), Vector3(11.4, 0, 14.3), Vector3(19.2, 0, 14.0), Vector3(19.3, 0, 8.3), Vector3(19.2, 0, 1.0), Vector3(12.9, 0, -4.4), Vector3(18.6, 0, -4.4),
]

## How much of the water is around the camera now, 0 to 1.
var wet := 0.0
## How far someone who drifts has come up out of it, 0 to 1. Only for what is heard.
var above := 0.0
var dress: MobyDeepDress

var _dry_for := 0.0
var _bed := 0.0
var _air: Environment
var _dry: Environment
var _camera: Camera3D
var _steps := PackedVector4Array()
var _next := 0
var _foot := 1.0
var _left_foot := Vector3.ZERO
var _sand: ShaderMaterial
var _beyond: ShaderMaterial
var _ring_age := -1.0
var _ring_from := Vector2.ZERO
var _ring_power := 0.0
var _hum: AudioStreamPlayer
var _dull: AudioEffectLowPassFilter
var _down_for := 0.0
var _squid_age := -1.0
var _squid_seen := false
var _dry_feet := true
var _brit: AudioStreamPlayer3D
var _city: Node3D # While it is hidden


func _ready() -> void:
	add_to_group(GROUP)
	_bed = global_position.y
	_steps.resize(STEPS)
	MobyDeep.tell(&"bed", _bed)
	var dry := PackedVector4Array()
	for rect: Rect2 in DRY:
		dry.append(Vector4(global_position.x + rect.get_center().x, global_position.z + rect.get_center().y, rect.size.x / 2.0, rect.size.y / 2.0))
	MobyDeep.tell(&"dry", dry)
	MobyDeep.set_lamp(MobyDeep.Lamp.STAIRS, to_global(Vector3(10.6, 5.2, -1.6)), 10.0, Vector3(0.62, 0.50, 0.32))
	_make_ground()
	_make_walls()
	_make_weeds()
	_make_snow()
	var water := PlaneMesh.new()
	water.size = HATCH.size + Vector2(0.3, 0.2)
	water.material = surface()
	part(water, Vector3(HATCH.get_center().x, SURFACE, HATCH.get_center().y))
	var porch := MobyDeepLock.plank(PORCH.size.x, [Vector2(0, 0), Vector2(MobyDeepLock.SLOPE, MobyDeepLock.STEP), Vector2(PORCH.end.y - 1.3, MobyDeepLock.STEP), Vector2(PORCH.end.y - 1.3, 0)])
	porch.position.z = 1.3
	add_child(porch)
	dress = MobyDeepDress.new()
	add_child(dress)
	remember()


static func of(node: Node) -> MobyDeepSea:
	return node.get_tree().get_first_node_in_group(GROUP) as MobyDeepSea


## The top of the water, from above or below.
static func surface() -> Material:
	return Blocks.material("#2f6a70 r0.05 a0.62 g0.12")


func _make_ground() -> void:
	_sand = MobyDeep.water("sand", {&"sand_picture": load("res://art/textures/moby_sand/color.jpg"), &"steps": _steps})
	MobyDeep.add(self, "sand", _sand)
	MobyDeep.add(self, "cliffs", MobyDeep.water("thing", {&"cliff": true}))
	MobyDeep.add(self, "rocks")


## Flat sheets that show open water. The ceiling leaves the stairs their hole.
func _make_walls() -> void:
	_beyond = MobyDeep.water("beyond", {&"sand_picture": load("res://art/textures/moby_sand/color.jpg")})
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := HEIGHT - 0.02
	_sheet(tool, Vector3(-WEST_EAST, 0, 1.3), Vector3(-WEST_EAST, top, SOUTH))
	_sheet(tool, Vector3(WEST_EAST, 0, -5), Vector3(WEST_EAST, top, SOUTH))
	_sheet(tool, Vector3(-WEST_EAST, 0, SOUTH), Vector3(WEST_EAST, top, SOUTH))
	for rect: Array in [[-WEST_EAST, 1.3, WEST_EAST, SOUTH], [8.0, -5.0, 8.15, 1.3], [10.05, -5.0, WEST_EAST, 1.3], [8.15, -5.0, 10.05, -4.9]]:
		_sheet(tool, Vector3(rect[0], top, rect[1]), Vector3(rect[2], top, rect[3]))
	MobyDeep.show_mesh(self, tool.commit(), _beyond).name = "Beyond"


## A flat rectangle between two corners that share a side of the room.
static func _sheet(tool: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var corners: Array[Vector3] = [a, Vector3(b.x, a.y, a.z), b, Vector3(a.x, b.y, a.z)]
	if is_equal_approx(a.x, b.x):
		corners = [a, Vector3(a.x, b.y, a.z), b, Vector3(a.x, a.y, b.z)]
	elif is_equal_approx(a.y, b.y):
		corners = [a, Vector3(b.x, a.y, a.z), b, Vector3(a.x, a.y, b.z)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(corners[i])


func _make_weeds() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 135
	var whole := AABB(Vector3(-20, 0, -5), Vector3(40, HEIGHT, 20))
	var leaf := MobyDeep.water("thing", {&"sway": 0.32})
	for kind: int in 2:
		var places: Array[Transform3D] = []
		var luck: Array[Color] = []
		for spot: Vector3 in KELP:
			for i: int in 6:
				var at := spot + Vector3(dice.randf_range(-1, 1), 0, dice.randf_range(-1, 1)) * 0.75
				at.x = clampf(at.x, -19.6, 19.6)
				at.z = clampf(at.z, 2.0 if at.x < 8.0 else -4.2, 14.4) # Leaves mustn't reach through into the rooms behind
				var tall := dice.randf_range(0.6, 1.75)
				places.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(1.1, tall, 1.1)), at))
				luck.append(Color(9, 0, 0, 0))
		MobyDeep.many(self, MobyDeep.mesh("kelp_%d" % (kind + 1)), leaf, places, luck, whole).name = "Kelp%d" % (kind + 1)
	var blades: Array[Transform3D] = []
	var none: Array[Color] = []
	while blades.size() < 210:
		var at := Vector3(dice.randf_range(-19, 19), 0.02, dice.randf_range(2.2, 14.6))
		var thick := sin(at.x * 0.9 + 1.0) * cos(at.z * 0.8) + 0.35 * sin(at.x * 2.7 + at.z * 2.1) # It grows in beds
		if thick < 0.45 or (absf(at.x) < 2.2 and at.z < 5.0) or at.distance_to(Vector3(9.1, 0, 3.4)) < 1.6 \
				or DRY.any(func(rect: Rect2) -> bool: return rect.grow(0.25).has_point(Vector2(at.x, at.z))):
			continue
		blades.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.6, 1.25)), at))
		none.append(Color(9, 0, 0, 0))
	MobyDeep.many(self, MobyDeep.mesh("grass"), leaf, blades, none, whole).name = "Grass"
	var stars: Array[Transform3D] = []
	none.clear()
	for at: Vector3 in [Vector3(-2.4, 0, 4.6), Vector3(3.1, 0, 9.4), Vector3(-6.1, 0, 5.9), Vector3(11.5, 0, 6.4), Vector3(-13.2, 0, 6.2), Vector3(16.4, 0, 2.6), Vector3(12.7, 0, -2.0), Vector3(6.7, 0, 11.8), Vector3(-17.3, 0, 5.4)]:
		stars.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.7, 1.2)), at + Vector3.UP * 0.075))
		none.append(Color(9, 0, 0, 0))
	MobyDeep.many(self, MobyDeep.mesh("star"), MobyDeep.thing(), stars, none, whole).name = "Stars"


func _make_snow() -> void:
	var whole := AABB(Vector3(-20, 0, -5), Vector3(40, HEIGHT, 20))
	_flecks(520, whole, MobyDeep.water("drift")).name = "Snow"
	# The meadow of brit, "the minute, yellow substance", at the foot of the stairs.
	_flecks(900, AABB(Vector3(11.5, 0, -5), Vector3(8.4, 4, 7)), MobyDeep.water("drift", {
		&"stays": true, &"middle": to_global(Vector3(16.1, 1.35, -1.7)), &"room": Vector3(7.0, 2.3, 5.6),
		&"color": Vector3(1.5, 0.98, 0.24), &"size": 0.0058})).name = "Brit"
	_brit = loop("loop_moby_deep_brit", Vector3(16.1, 1.2, -1.7), -8.0, 9.0)
	_hum = AudioStreamPlayer.new()
	Sounds.set_up()
	_hum.stream = Sounds.stream("loop_moby_deep_sea")
	_hum.volume_linear = 0.0
	add_child(_hum)


func _flecks(count: int, room: AABB, material: Material) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = count
	var places: Array[Transform3D] = []
	var luck: Array[Color] = []
	for i: int in count:
		places.append(Transform3D.IDENTITY)
		luck.append(Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var square := QuadMesh.new()
	square.size = Vector2(2, 2)
	return MobyDeep.many(self, square, material, places, luck, room)


## How much of the sea is at a point: all of it on the bed, none in the dry rooms and
## the locks that are pumped out, and none above the surface in the stairwell.
func depth_at(point: Vector3) -> float:
	var at := to_local(point)
	var south := at.z > 1.15 and at.z < 15.0 and absf(at.x) < 20.0
	var stairs := at.x > 8.0 and at.x < 20.0 and at.z > -4.95 and at.z <= 1.3
	if at.y < -1.0 or at.y > SURFACE or not (south or stairs):
		return 0.0
	if at.y < MobyDeepLock.HIGH:
		if PORCH.has_point(Vector2(at.x, at.z)):
			return 0.0
		for lock: MobyDeepLock in get_tree().get_nodes_in_group(MobyDeepLock.GROUP):
			if lock.holds(point):
				return 1.0 if lock.is_under(point) else 0.0
	return 1.0


## Puts the dress on whoever is in the water, and takes it off once they are dry.
func _dive(delta: float) -> void:
	var player := MobyDeep.player_near(self)
	if player == null:
		return
	var height := player.global_position.y - _bed
	if height < -1.0 or height > 9.0:
		if player.diving or dress.on:
			player.diving = false
			dress.wear(false)
		return
	player.diving = depth_at(player.global_position + Vector3.UP * 0.9) > 0.5
	var here := to_local(player.global_position)
	player.dive_top = INF if HATCH.has_point(Vector2(here.x, here.z)) else _bed + minf(DIVE_TOP, MobyDeepHull.room_under(Vector2(here.x, here.z)))
	var wading := player.diving or depth_at(player.global_position + Vector3.UP * 0.3) > 0.5
	_dry_for = 0.0 if wading else _dry_for + delta
	if wading:
		dress.chosen = false
		dress.wear(true)
		if player.diving:
			dress.explain(player)
	elif dress.on and _dry_for > 1.0 and not (dress.chosen and _is_at_rack(player)):
		dress.wear(false)


## Someone who puts a dress on in a dry room is on their way down. It stays on beside the rack, and
## comes off by itself if they walk away from it, sit down or go into the elevator.
func _is_at_rack(player: Player) -> bool:
	var here := to_local(player.global_position)
	if player.seat != null or player.station != null or here.z < 1.1 and absf(here.x) < 1.6:
		return false
	return get_tree().get_nodes_in_group(MobyDeepRack.GROUP).any(func(rack: Node) -> bool:
		return (rack as Node3D).global_position.distance_to(player.global_position) < NEAR_RACK)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_hide_city(camera)
	_dive(delta)
	var deep := depth_at(camera.global_position)
	if deep <= 0.0 and wet <= 0.0:
		if not _dry_feet:
			_dry_feet = true
			_dry_off()
		return
	_dry_feet = false
	# Coming down the stairs it follows the height, and through a doorway it eases.
	wet = move_toward(wet, deep, delta * EASE)
	_breathe(camera)
	_listen()
	var player := MobyDeep.player_near(self)
	if player == null:
		return
	var going := Vector2(player.velocity.x, player.velocity.z).length()
	var feet := player.global_position
	MobyDeep.tell(&"swimmer", Vector4(feet.x, feet.y, feet.z, going))
	_leave_steps(delta, player)
	_spread_ring(delta)
	if deep > 0.5:
		_down_for += delta
		var here := to_local(feet)
		if absf(here.z - KEEL) < 1.2 and here.x > -16.0 and here.x < 12.0 and here.y < 0.5:
			Pequod.enter(self, "deep")
		_watch_for_squid(delta, camera)
	var in_brit := deep > 0.0 and to_local(feet).x > 12.4 and to_local(feet).z < 1.3
	_brit.volume_linear = move_toward(_brit.volume_linear, clampf(going / 2.6, 0.0, 1.0) * 0.6 if in_brit else 0.0, delta * 2.0)
	if _brit.playing != (_brit.volume_linear > 0.0):
		_brit.playing = _brit.volume_linear > 0.0


## No room down here has a window, so the city needn't be drawn behind the walls.
func _hide_city(camera: Camera3D) -> void:
	var height := camera.global_position.y - _bed
	var here := to_local(camera.global_position)
	var shut_in := height > -1.0 and (height < NO_WINDOWS or height < HEIGHT and not HATCH.grow(1.6).has_point(Vector2(here.x, here.z))) # From near the stairs' hole more can be seen
	if shut_in == (_city != null) or not is_visible_in_tree(): # Out in the boat the whole floor is away.
		return
	if not shut_in:
		_show_city()
		return
	var player := MobyDeep.player_near(self)
	var city := player.get_parent().get_node_or_null(^"City") as Node3D if player != null else null
	if city != null and city.visible:
		_city = city
		_city.hide()


func _show_city() -> void:
	if is_instance_valid(_city):
		var floors := FloorManager.containing(self) # By now it may have gone on to the basement
		_city.visible = floors == null or floors.level > 0
	_city = null


## Gives the camera an air of its own, so the building's is never touched.
func _breathe(camera: Camera3D) -> void:
	if _camera != camera:
		_give_back_air()
		if camera.environment != null: # Somebody else's camera, with plans of its own.
			return
		_dry = get_viewport().find_world_3d().environment
		if _dry == null:
			return
		_air = _dry.duplicate() as Environment
		_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_air.fog_enabled = true
		_air.fog_sky_affect = 0.0
		_camera = camera
		_camera.environment = _air
	if _air == null:
		return
	_air.fog_density = lerpf(_dry.fog_density, THICK, wet)
	_air.fog_light_color = _dry.fog_light_color.lerp(WATER, sqrt(wet))
	_air.ambient_light_color = Color(0.36, 0.43, 0.55).lerp(Color(0.30, 0.55, 0.58), wet)
	_air.ambient_light_energy = lerpf(_dry.ambient_light_energy, 0.34, wet)


func _give_back_air() -> void:
	if is_instance_valid(_camera) and _camera.environment == _air:
		_camera.environment = null
	_camera = null
	_air = null


## Sound gets duller the more water there is.
func _listen() -> void:
	if not _hum.playing:
		_hum.play()
	var under := wet * (1.0 - above)
	_hum.volume_linear = under * 0.5
	if _dull == null:
		_dull = AudioEffectLowPassFilter.new()
		_dull.resonance = 0.35
		AudioServer.add_bus_effect(AudioServer.get_bus_index(Sounds.ROOM_BUS), _dull)
	_dull.cutoff_hz = 20000.0 * pow(0.085, under)


func _dry_off() -> void:
	_give_back_air()
	_hum.stop()
	_brit.stop()
	if _dull != null:
		var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
		for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == _dull:
				AudioServer.remove_bus_effect(bus, i)
		_dull = null


## Each footfall wakes what lives in the silt, and it fades.
func _leave_steps(delta: float, player: Player) -> void:
	var feet := player.global_position
	if player.is_on_floor() and feet.y < _bed + 0.5 and feet.distance_to(_left_foot) > 0.62:
		var side := Vector3(feet.z - _left_foot.z, 0, _left_foot.x - feet.x).normalized() * 0.11 * _foot
		_foot = -_foot
		_left_foot = feet
		_steps[_next] = Vector4(feet.x + side.x, feet.z + side.z, 0, 0.85)
		_next = (_next + 1) % STEPS
	var changed := false
	for i: int in STEPS:
		if _steps[i].w > 0.0:
			_steps[i].w = maxf(_steps[i].w - delta * 0.2, 0.0)
			changed = true
	if changed:
		_sand.set_shader_parameter(&"steps", _steps)


## A ring of small lights goes out over the bed from here.
func ring(from: Vector3, strength := 1.0) -> void:
	_ring_from = Vector2(from.x, from.z)
	_ring_age = 0.0
	_ring_power = strength


func _spread_ring(delta: float) -> void:
	if _ring_age < 0.0:
		return
	_ring_age += delta
	var left := maxf(1.0 - _ring_age / 7.0, 0.0)
	MobyDeep.tell(&"pulse", Vector4(_ring_from.x, _ring_from.y, _ring_age * RING_SPEED, _ring_power * left))
	if left <= 0.0:
		_ring_age = -1.0


## Seen once, far off, and only by someone already looking that way.
func _watch_for_squid(delta: float, camera: Camera3D) -> void:
	if _squid_age >= 0.0:
		_squid_age += delta
		_show_squid()
		return
	if _squid_seen or _down_for < SQUID_AFTER:
		return
	var way := -camera.global_basis.z
	if Vector2(way.x, way.z).normalized().dot(Vector2(0.96, 0.28)) > 0.86 and absf(way.y) < 0.35:
		raise_squid()


func raise_squid() -> void:
	_squid_seen = true
	_squid_age = 0.0
	sound("moby_deep_squid", Vector3(18, 2, 8), -6.0)


func is_squid_up() -> bool:
	return _squid_age >= 0.0


func _show_squid() -> void:
	var share := _squid_age / SQUID_SECONDS
	var at := to_global(Vector3(36.0, 2.0 + 4.0 * sin(share * PI), 12.0))
	_beyond.set_shader_parameter(&"squid", Vector4(at.x, at.y, at.z, pow(sin(minf(share, 1.0) * PI), 1.4)))
	if share >= 1.0:
		_beyond.set_shader_parameter(&"squid", Vector4.ZERO)
		_squid_age = -1.0


func capture() -> Dictionary:
	return {"squid": _squid_seen}


func restore(state: Dictionary) -> void:
	_squid_seen = bool(state.get("squid", false))


func _exit_tree() -> void:
	_show_city()
	_dry_off()
	var player := MobyDeep.player_near(self)
	if player != null:
		player.diving = false
	MobyDeep.forget()
