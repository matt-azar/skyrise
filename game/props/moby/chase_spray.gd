class_name MobyChaseSpray
extends MultiMeshInstance3D
## Puffs of spray, breath and mist, all drawn at once. They are thrown, fall and fade.

const MOST := 260
const GRAVITY := 7.0

var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array() # 0 is unused
var _size := PackedFloat32Array()
var _grow := PackedFloat32Array()
var _solid := PackedFloat32Array()
var _kind := PackedFloat32Array()
var _turn := PackedFloat32Array()
var _fall := PackedFloat32Array()
var _buffer := PackedFloat32Array()
var _next := 0
var _alive := 0
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	_at.resize(MOST)
	_way.resize(MOST)
	_age.resize(MOST)
	_life.resize(MOST)
	_size.resize(MOST)
	_grow.resize(MOST)
	_solid.resize(MOST)
	_kind.resize(MOST)
	_turn.resize(MOST)
	_fall.resize(MOST)
	_buffer.resize(MOST * 16)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/moby/chase_spray.gdshader")
	material.set_shader_parameter(&"puffs", load("res://art/models/moby_chase/spray.webp"))
	material.render_priority = 2
	material_override = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000)


## Throws `count` puffs from around `at`. `kind` is 0 for mist and 2 for drops.
func throw(count: int, at: Vector3, spread: Vector3, way: Vector3, wild: float, size: float, life: float, solid := 0.7, kind := 0, fall := 1.0, grow := 1.4) -> void:
	for i: int in count:
		var k := _next
		_next = (_next + 1) % MOST
		_at[k] = at + Vector3(_dice.randf_range(-1, 1) * spread.x, _dice.randf_range(-1, 1) * spread.y, _dice.randf_range(-1, 1) * spread.z)
		_way[k] = way + Vector3(_dice.randfn(), _dice.randfn(), _dice.randfn()) * wild
		_age[k] = 0.0
		_life[k] = life * _dice.randf_range(0.7, 1.3)
		_size[k] = size * _dice.randf_range(0.65, 1.35)
		_grow[k] = grow
		_solid[k] = solid * _dice.randf_range(0.7, 1.0)
		_kind[k] = kind + _dice.randi_range(0, 1)
		_turn[k] = _dice.randf() * TAU if kind < 2 else _dice.randf_range(-0.5, 0.5) # Drops fall downward.
		_fall[k] = fall
	_alive = MOST


func clear() -> void:
	_life.fill(0.0)
	multimesh.visible_instance_count = 0
	_alive = 0


func tick(delta: float, wind: Vector3) -> void:
	if _alive == 0:
		return
	var shown := 0
	for i: int in MOST:
		var life := _life[i]
		if life <= 0.0:
			continue
		var age := _age[i] + delta
		if age >= life:
			_life[i] = 0.0
			continue
		_age[i] = age
		var way := _way[i]
		way.y -= GRAVITY * _fall[i] * delta
		way = way.lerp(wind, minf(delta * (0.9 - 0.6 * _fall[i]), 1.0))
		_way[i] = way
		var at := _at[i] + way * delta
		_at[i] = at
		var t := age / life
		var size := _size[i] * (1.0 + (_grow[i] - 1.0) * t)
		var o := shown * 16
		_buffer[o] = size
		_buffer[o + 1] = 0.0
		_buffer[o + 2] = 0.0
		_buffer[o + 3] = at.x
		_buffer[o + 4] = 0.0
		_buffer[o + 5] = size
		_buffer[o + 6] = 0.0
		_buffer[o + 7] = at.y
		_buffer[o + 8] = 0.0
		_buffer[o + 9] = 0.0
		_buffer[o + 10] = size
		_buffer[o + 11] = at.z
		_buffer[o + 12] = _solid[i] * minf(t * 9.0, 1.0) * (1.0 - t) * (1.0 - t * 0.4)
		_buffer[o + 13] = _kind[i]
		_buffer[o + 14] = _turn[i] + t * 0.6
		_buffer[o + 15] = 0.0
		shown += 1
	_alive = shown
	multimesh.visible_instance_count = shown
	if shown > 0:
		multimesh.buffer = _buffer
