class_name HauntedCongregation
extends Prop
## The people in the pews. The spirit lantern shows them, and they come in one
## by one, creaking, when somebody sits in the last pew. Then they turn round.
##
## The origin is on the floor at the front row, facing the bier at -Z.

const ROW := 1.15
const FIRST := 3.0 # Seconds before the first arrives.
## Row and x of each place.
const PLACES: Array[Vector2] = [Vector2(0, -1.65), Vector2(1, 2.3), Vector2(0, 2.95), Vector2(2, -2.95), Vector2(1, -1.65), Vector2(2, 1.65), Vector2(0, -3.6), Vector2(1, 3.6),
	Vector2(2, -4.25), Vector2(1, -3.6), Vector2(0, 4.25), Vector2(2, 3.6)]

var arrived := 0

var _people: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _veils: Array[HauntedVeil] = []
var _pews: Array[HauntedPew] = []
var _until := FIRST
var _staring := 0.0


func _ready() -> void:
	var pale := ShaderMaterial.new()
	pale.shader = load("res://game/props/haunted/trade/pale.gdshader") as Shader
	pale.set_shader_parameter(&"presence", 0.55)
	var bust := HauntedShapes.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.15, 0.2), Vector2(0.2, 0.42), Vector2(0.17, 0.5), Vector2(0.06, 0.55), Vector2(0.05, 0.6)]), pale, 14)
	var skull := HauntedShapes.sphere(Vector3(0.17, 0.23, 0.2), pale, 14)
	var top_hat := HauntedShapes.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.09, 0.01), Vector2(0.09, 0.17), Vector2(0, 0.17)]), pale, 14)
	var bonnet := HauntedShapes.sphere(Vector3(0.24, 0.24, 0.22), pale, 12)
	for i: int in PLACES.size():
		var person := pivot(Vector3(PLACES[i].x, 0.47, PLACES[i].y * 0.0 + PLACES[i].x * 0.0))
		person.position = Vector3(PLACES[i].y, 0.47, PLACES[i].x * ROW)
		person.rotation.y = PI
		_plain(bust, Vector3.ZERO, person)
		var head := pivot(Vector3(0, 0.72, 0.01), person)
		_plain(skull, Vector3.ZERO, head)
		if i % 3 == 0:
			_plain(top_hat, Vector3(0, 0.07, 0), head)
		elif i % 3 == 1:
			_plain(bonnet, Vector3(0, 0.03, -0.04), head)
		_people.append(person)
		_heads.append(head)
		_veils.append(HauntedVeil.over(person))
	FloorManager.when_complete(_find_pews)


func _plain(mesh: Mesh, at: Vector3, parent: Node3D) -> void:
	var node := part(mesh, at, parent)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 0.0


func _find_pews() -> void:
	for node: Node in get_parent().get_children():
		if node is HauntedPew and (node as HauntedPew).row == 4:
			_pews.append(node)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 14.0:
		return
	var sitter: Player = null
	for pew: HauntedPew in _pews:
		sitter = sitter if sitter != null else pew.sitter()
	_staring = maxf(_staring - delta, 0.0)
	for i: int in _heads.size():
		var goal := 0.0
		if _staring > 0.0 and house.player() != null:
			var away := _people[i].to_local(house.player().camera.global_position)
			goal = clampf(atan2(away.x, away.z), -2.7, 2.7)
		_heads[i].rotation.y = lerp_angle(_heads[i].rotation.y, goal, 1.0 - exp(-1.3 * delta))
	if sitter == null:
		if arrived > 0:
			_send_away()
		return
	_until -= delta
	if _until > 0.0:
		return
	if arrived < PLACES.size():
		_seat(arrived)
		arrived += 1
		_until = randf_range(1.6, 4.0)
		if arrived == PLACES.size():
			_until = 6.0
	else:
		_until = randf_range(18.0, 30.0)
		if house.is_restless():
			_staring = 5.0
			sound("haunted_trade_pew_0", Vector3(-1.6, 0.8, ROW), -10.0)
			house.gutter(global_position + Vector3.UP, 9.0)


func _seat(index: int) -> void:
	_veils[index].forced = true
	sound("haunted_trade_pew_%d" % (index % 3), _people[index].position, -6.0, randf_range(0.85, 1.1))
	if index == 4 or index == 9:
		sound("haunted_trade_cough", _people[index].position + Vector3(0, 0.7, 0), -14.0, 0.95 if index == 4 else 1.25)


func _send_away() -> void:
	arrived = 0
	_until = FIRST
	_staring = 0.0
	sound("haunted_trade_pew_1", Vector3(2.0, 0.8, 0), -8.0, 0.9)
	for veil: HauntedVeil in _veils:
		veil.forced = false
