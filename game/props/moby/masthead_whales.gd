class_name MobyMastheadWhales
extends Node3D
## Whales among the streets and rivers of the city, for whoever keeps a lookout.
##
## One rises at a time, blows three times, rolls and shows its flukes. Nothing here
## moves unless somebody is watching with `watch`. The places can be seen from the
## masthead or the loft's north windows: see tools/moby/masthead_spots.py.

signal rose
signal sounded

enum Kind {SPERM, RIGHT, FIN, SPIRIT}

const GROUP := &"moby_masthead_whales"
const LAYER := 2 # Outdoors, with the city.
## Where, with the way the street runs in degrees in the middle.
const SOUTH: Array[Vector3] = [
	Vector3(-467, 90, 351), Vector3(-589, 270, 430), Vector3(-782, 0, 385), Vector3(-803, 90, 589), Vector3(-1057, 180, 781), Vector3(-1026, 270, 509),
	Vector3(-783, 180, 1177), Vector3(-1480, 20, 1140), Vector3(-1480, 0, 690), Vector3(-1750, 200, 870), Vector3(-1750, 180, 1320), Vector3(-2110, 0, 1410),
	Vector3(-2110, 160, 1050), Vector3(-2020, 0, 2580), Vector3(-1750, 160, 2220),
]
const NORTH: Array[Vector3] = [
	Vector3(490, 40, -330), Vector3(90, 90, -1230), Vector3(-20, 270, -1260), Vector3(170, 120, -1210), Vector3(500, 200, -320), Vector3(2100, 0, -2120), Vector3(2460, 180, -2240),
]
const STAY := 21.5 # Seconds, from the first blow to the flukes.
const BLOWS: Array[float] = [0.8, 5.6, 10.4]
const BLOW := 4.2
const DARK := "#161b20 r0.32"

var kind := Kind.SPERM
var spot := SOUTH[0]
var age := -1.0 ## Seconds since it rose, or below 0 while there is nothing to see.
var pause := 3.0
var called := false

var _watchers: Array[Node] = []
var _facing := SOUTH
var _whale: Node3D
var _backs: Array[MeshInstance3D] = []
var _flukes: MeshInstance3D
var _spout: MeshInstance3D
var _foam: MeshInstance3D
var _mists: Array[ShaderMaterial] = []
var _count := 0


static func of(node: Node) -> MobyMastheadWhales:
	return node.get_tree().get_first_node_in_group(GROUP) as MobyMastheadWhales if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	top_level = true
	set_process(false)


## Starts keeping whales for someone. `north` looks over the park instead of downtown.
func watch(who: Node, north := false) -> void:
	if _whale == null:
		_build()
	_watchers.erase(who)
	_watchers.append(who)
	var facing := NORTH if north else SOUTH
	if facing != _facing or age < 0.0:
		_facing = facing
		_plan()
		pause = 2.5
	set_process(true)


func unwatch(who: Node) -> void:
	_watchers.erase(who)
	if _watchers.is_empty():
		set_process(false)
		if _whale != null:
			_whale.hide()
		age = -1.0


func is_up() -> bool:
	return age >= 0.0 and age < STAY - 1.5


## Where to look, in the world: the middle of the spout.
func where() -> Vector3:
	return Vector3(spot.x, 0.0, spot.z) + Vector3.UP * length_of() * 0.3


## A whale far away has to be larger to be seen at all. None of them is a possible size.
func length_of() -> float:
	var far := Vector2(spot.x, spot.z).length()
	return clampf(far * 0.085, 46.0, 190.0)


## Goes down early, as they do when called.
func sound_now() -> void:
	called = true
	age = maxf(age, 13.4)


func _plan() -> void:
	var last := spot
	age = -1.0
	called = false
	_count += 1
	while spot == last or not spot in _facing:
		spot = _facing.pick_random()
	kind = randi() % 3 as Kind
	if _facing == SOUTH and _count > 4 and randf() < 0.12: # The spirit-spout, off the Hudson shore.
		kind = Kind.SPIRIT
		spot = SOUTH[-1]
	pause = randf_range(5.0, 12.0)


func _process(delta: float) -> void:
	if age < 0.0:
		pause -= delta
		if pause > 0.0:
			return
		age = 0.0
		_rise()
	var before := age
	age += delta
	if age >= STAY:
		_whale.hide()
		sounded.emit()
		_plan()
		return
	_pose()
	for at: float in BLOWS:
		if before < at and age >= at and age < 13.0 and kind != Kind.SPIRIT:
			_hear("moby_masthead_blow", -9.0)
	if before < 18.3 and age >= 18.3 and kind != Kind.SPIRIT:
		_hear("moby_masthead_flukes", -8.0)


func _rise() -> void:
	var long := length_of()
	_whale.show()
	_whale.global_position = Vector3(spot.x, -0.1 if absf(spot.x) < 1400.0 else -2.0, spot.z)
	_whale.rotation = Vector3(0, deg_to_rad(spot.y), 0)
	_whale.scale = Vector3.ONE * long
	for i: int in _backs.size():
		_backs[i].visible = i == mini(kind, 2) and kind != Kind.SPIRIT
	_flukes.visible = kind != Kind.SPIRIT
	_spout.material_override = _mists[0 if kind == Kind.SPIRIT else int(kind)]
	var look := _spout.material_override as ShaderMaterial
	# It leans the way the whale goes, whichever side of the street we see.
	var eye := (_watchers[-1] as Node3D).global_position if not _watchers.is_empty() else Vector3.ZERO
	var toward := (Vector3(spot.x, 0, spot.z) - Vector3(eye.x, 0, eye.z)).normalized()
	var ahead := Vector3(sin(deg_to_rad(spot.y)), 0, cos(deg_to_rad(spot.y)))
	look.set_shader_parameter(&"flip", 1.0 if ahead.dot(toward.cross(Vector3.UP)) <= 0.05 else -1.0)
	look.set_shader_parameter(&"tint", Color(0.9, 0.95, 1.0, 0.95) if kind == Kind.SPIRIT else Color(0.72, 0.79, 0.88, 0.92))
	_spout.scale = [Vector3(0.52, 0.6, 1), Vector3(0.6, 0.72, 1), Vector3(0.42, 1.0, 1), Vector3(0.62, 1.15, 1)][kind]
	_spout.position = Vector3(0, 0.03, 0.32 if kind in [Kind.SPERM, Kind.SPIRIT] else 0.2)
	_pose()
	rose.emit()


func _pose() -> void:
	var up := smoothstep(0.0, 2.2, age)
	var roll := smoothstep(13.4, 18.0, age)
	var on := _whale.basis.orthonormalized().z * age * 0.004 * length_of()
	_whale.global_position = Vector3(spot.x + on.x, _whale.global_position.y, spot.z + on.z)
	var back := _backs[mini(kind, 2)]
	# It lifts its head, lies along the surface, then goes over like a wheel.
	back.rotation.x = -0.16 * (1.0 - up) + 0.5 * roll
	back.position = Vector3(0, -0.085 * (1.0 - up) - 0.028 + 0.02 * sin(age * 1.3) * up + 0.05 * sin(PI * minf(roll * 1.5, 1.0)) - 0.22 * smoothstep(0.35, 1.0, roll), 0.1 * roll)
	var tail := smoothstep(15.6, 18.0, age) * (1.0 - smoothstep(18.4, 21.0, age))
	_flukes.position = Vector3(0, -0.34 + 0.4 * tail, -0.22)
	# Broadside to whoever is watching, as nearly as it ever happens.
	var way := atan2(-_whale.global_position.x, -_whale.global_position.z)
	_flukes.rotation = Vector3(lerpf(-0.9, 0.25, smoothstep(16.4, 19.6, age)), way - _whale.rotation.y + 0.35, 0)
	_flukes.scale = Vector3.ONE * 1.8
	var since := -1.0
	for at: float in BLOWS:
		if age >= at and age < 13.4 + 1.5:
			since = age - at
	_spout.visible = since >= 0.0 and since < BLOW
	if _spout.visible:
		var look := _spout.material_override as ShaderMaterial
		look.set_shader_parameter(&"risen", 1.0 - pow(1.0 - minf(since / 0.9, 1.0), 2.5))
		look.set_shader_parameter(&"gone", smoothstep(1.3, BLOW, since))
		look.set_shader_parameter(&"drift", -0.05 * since)
	_foam.scale = Vector3(0.34, 1, 1.0) * (0.75 + 0.25 * up)
	(_foam.material_override as ShaderMaterial).set_shader_parameter(&"gone", 1.0 - up * (1.0 - smoothstep(18.5, STAY, age)) * (0.25 if kind == Kind.SPIRIT else 0.8))


func _hear(id: String, volume: float) -> void:
	if _watchers.is_empty():
		return
	var by := _watchers[-1] as Node3D
	var way := (where() - by.global_position).normalized()
	Sounds.play(by, id, by.to_local(by.global_position + way * 5.0), volume, randf_range(0.92, 1.05))


func _build() -> void:
	_whale = Node3D.new()
	_whale.name = "Whale"
	add_child(_whale)
	for which: int in 3:
		var art := BowlingAssembly.new()
		# A back is a long low body, one unit from nose to tail and mostly under the street.
		var girth: Array[Vector2] = []
		var profile: Array = [[0.03, 0.085, 0.1, 0.103, 0.1, 0.088, 0.066, 0.044, 0.026, 0.01], [0.02, 0.07, 0.11, 0.125, 0.125, 0.11, 0.08, 0.05, 0.028, 0.01], [0.008, 0.035, 0.06, 0.074, 0.08, 0.077, 0.064, 0.046, 0.027, 0.01]][which]
		for i: int in profile.size():
			girth.append(Vector2(float(profile[profile.size() - 1 - i]), float(i) / (profile.size() - 1)))
		art.lathe(girth, Vector3(0, 0, -0.5), DARK, Vector3(90, 0, 0), 22)
		if which == Kind.SPERM: # A hump, and knuckles after it.
			for i: int in 5:
				art.ball(Vector3(0.03 - i * 0.003, 0.04 - i * 0.005, 0.07 - i * 0.008), Vector3(0, 0.066 - i * 0.012, -0.13 - i * 0.06), DARK)
			art.ball(Vector3(0.05, 0.035, 0.07), Vector3(-0.02, 0.085, 0.4), DARK)
		elif which == Kind.FIN:
			art.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.03, 0.028), Vector2(0.0, 0.05), Vector2(0.002, 0.03)]), 0.006, Vector3(0, 0.045, -0.24), DARK, Vector3(0, -90, 0))
		else: # The bonnet, pale with whale lice.
			for i: int in 5:
				art.ball(Vector3(0.03, 0.02, 0.035), Vector3(0.012 * (i % 2 * 2 - 1), 0.055 + 0.011 * minf(i, 3), 0.47 - i * 0.03), "#6f6f68 r0.9")
		_backs.append(_part(art.build()))
	var tail := BowlingAssembly.new()
	var half: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.03, 0.045), Vector2(0.085, 0.085), Vector2(0.14, 0.1), Vector2(0.165, 0.094), Vector2(0.12, 0.112), Vector2(0.06, 0.122), Vector2(0.018, 0.115), Vector2(0.0, 0.1)]
	var outline := PackedVector2Array(half)
	for i: int in range(half.size() - 2, 0, -1):
		outline.append(half[i] * Vector2(-1, 1))
	tail.prism(outline, 0.009, Vector3.ZERO, DARK)
	tail.lathe([Vector2(0.03, -0.2), Vector2(0.021, -0.08), Vector2(0.014, 0.0), Vector2(0.004, 0.05)], Vector3.ZERO, DARK, Vector3.ZERO, 12)
	_flukes = _part(tail.build())
	for i: int in 3:
		_mists.append(MobyMastheadKit.mist(Rect2(0.25 * i, 0, 0.25, 1)))
	var plume := QuadMesh.new()
	plume.size = Vector2.ONE
	plume.center_offset = Vector3(0, 0.5, 0)
	_spout = _part(plume)
	_spout.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2))
	var flat := PlaneMesh.new()
	flat.size = Vector2(1, 1.2)
	_foam = _part(flat)
	var foam := MobyMastheadKit.mist(Rect2(0.75, 0, 0.25, 0.5))
	foam.set_shader_parameter(&"upright", false)
	foam.set_shader_parameter(&"tint", Color(0.55, 0.62, 0.7, 0.8))
	_foam.material_override = foam
	_foam.position.y = 0.012
	_whale.hide()


func _part(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.layers = LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_whale.add_child(node)
	return node
