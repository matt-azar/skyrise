class_name HospitalPharmacyWonder
extends Node3D
## What the visitor's own medicine does: for a minute their footsteps ring like glass,
## and small lights the color of the medicine rise round them. Nothing else at all.

const SECONDS := 60.0
const LIGHTS := 48
const TUNE: Array[int] = [0, 4, 7, 9, 12, 9, 14, 7, 16, 12, 19, 14, 21, 16, 12, 7]

var _player: Player
var _left := SECONDS
var _steps := 0
var _lights: MultiMesh
var _dice := RandomNumberGenerator.new()
var _where: PackedVector3Array = []


func _init(player: Player, color: Color) -> void:
	name = "Wonder"
	_player = player
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color.lerp(Color.WHITE, 0.35)
	_lights = MultiMesh.new()
	_lights.transform_format = MultiMesh.TRANSFORM_3D
	_lights.mesh = Shapes.sphere(Vector3.ONE * 0.012, paint, 6)
	_lights.instance_count = LIGHTS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _lights
	node.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	node.top_level = true
	add_child(node)


func _ready() -> void:
	_player.stepped.connect(_on_step)
	for i: int in LIGHTS:
		_where.append(_place(_dice.randf_range(-0.2, 2.2)))


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.stepped.is_connected(_on_step):
		_player.stepped.disconnect(_on_step)


func _place(height: float) -> Vector3:
	var turn := _dice.randf() * TAU
	return _player.global_position + Vector3(cos(turn) * _dice.randf_range(0.5, 2.2), height, sin(turn) * _dice.randf_range(0.5, 2.2))


func _on_step(_speed: float) -> void:
	Sounds.play(_player, "hospital_pharmacy_note", Vector3.ZERO, -8.0, pow(2.0, (TUNE[_steps % TUNE.size()] - 12) / 12.0))
	_steps += 1


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var strong := smoothstep(0.0, 6.0, _left) * smoothstep(0.0, 1.5, SECONDS - _left)
	for i: int in LIGHTS:
		_where[i] += Vector3(sin(_left * 1.3 + i) * 0.12, 0.16 + 0.07 * sin(i * 3.7), cos(_left * 1.1 + i * 2.0) * 0.12) * delta
		if _where[i].y > _player.global_position.y + 2.3 or _where[i].distance_to(_player.global_position) > 4.0:
			_where[i] = _place(-0.1)
		var size := strong * (0.4 + 0.6 * absf(sin(_left * 1.7 + i * 1.9)))
		_lights.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), _where[i]))
