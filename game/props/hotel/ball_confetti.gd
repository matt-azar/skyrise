class_name HotelBallConfetti
extends Prop
## Confetti on the dance floor. Feet push it aside, so it keeps the path of
## whoever crossed it: the player, and somebody before them.

const PAINTS: Array[Color] = [Color("d8b050"), Color("a8303c"), Color("e8dcc0"), Color("2f7a5e"), Color("caa0a8")]

@export var count := 1500
@export var area := Vector2(12.0, 5.5)

var _where: PackedVector2Array = []
var _turns: PackedFloat32Array = []
var _flakes: MultiMeshInstance3D
var _visits := 0


func _ready() -> void:
	add_to_group(&"hotel_confetti")
	remember()
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.5
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var flake := QuadMesh.new()
	flake.size = Vector2(0.022, 0.022)
	flake.orientation = PlaneMesh.FACE_Y
	flake.material = paint
	_flakes = MultiMeshInstance3D.new()
	_flakes.multimesh = MultiMesh.new()
	_flakes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_flakes.multimesh.use_colors = true
	_flakes.multimesh.mesh = flake
	_flakes.multimesh.instance_count = count
	_flakes.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)
	for i: int in count:
		var at := Vector2(clampf(dice.randfn(0, 0.42), -1, 1) * area.x / 2.0, clampf(dice.randfn(0, 0.45), -1, 1) * area.y / 2.0)
		_where.append(at)
		_turns.append(dice.randf() * TAU)
		_flakes.multimesh.set_instance_color(i, PAINTS[dice.randi() % PAINTS.size()])
		_put(i)
	_walk_across()
	FloorManager.when_complete(_listen)


func capture() -> Variant:
	return _visits + 1


func restore(state: Variant) -> void:
	_visits = int(state)
	_walk_across()


## Footprints of someone who crossed the floor and turned once on the way. They
## come from another side on each visit.
func _walk_across() -> void:
	var turned := _visits * 1.3
	for i: int in 26:
		var along := (i / 25.0 - 0.5) * 2.0
		var curl := along * TAU * 0.9
		var at := Vector2(along * area.x * 0.46, sin(along * 2.4) * area.y * 0.22) + Vector2(cos(curl), sin(curl)) * 0.8 * (1.0 - absf(along))
		at = at.rotated(sin(turned) * 0.3)
		_clear(at + Vector2(0, 0.09 if i % 2 == 0 else -0.09), 0.17)


## Clears a footprint at a place in the world.
func tread(at: Vector3, radius := 0.2) -> void:
	var local := to_local(at)
	if absf(local.y) < 1.0 and absf(local.x) < area.x / 2.0 + 0.5 and absf(local.z) < area.y / 2.0 + 0.5:
		_clear(Vector2(local.x, local.z), radius)


func _listen() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.stepped.connect(func(_speed: float) -> void: tread(player.global_position))


func _clear(at: Vector2, radius: float) -> void:
	for i: int in _where.size():
		var away := _where[i] - at
		if away.length_squared() < radius * radius:
			_where[i] = at + away.normalized() * (radius + away.length() * 0.25)
			_turns[i] += 1.0
			_put(i)


func _put(i: int) -> void:
	var turn := Basis(Vector3.UP, _turns[i]) * Basis(Vector3.RIGHT, sin(_turns[i] * 7.0) * 0.12)
	_flakes.multimesh.set_instance_transform(i, Transform3D(turn, Vector3(_where[i].x, 0.004 + (i % 9) * 0.0004, _where[i].y)))
