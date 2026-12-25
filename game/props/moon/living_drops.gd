class_name MoonLivingDrops
extends MultiMeshInstance3D
## Water, coffee and anything else that is poured. In a sixth of the gravity it comes down as
## slow, wobbling blobs, and those that land hop once.

const MOST := 72
const G := 1.62

## How far down it lands, from this node.
var floor_y := -0.3
var pouring := false
var spread := 0.004
var rate := 26.0
var blob := 0.0075
var push := Vector3(0, -0.12, 0)
## Called when a blob lands, at most ten times a second.
var landed := Callable()

var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _size := PackedFloat32Array()
var _next := 0
var _due := 0.0
var _quiet := 0.0
var _clock := 0.0


func _init(color: Color, at: Vector3, low: float) -> void:
	position = at
	floor_y = low
	var drop := SphereMesh.new()
	drop.radius = 1.0
	drop.height = 2.0
	drop.radial_segments = 10
	drop.rings = 6
	var wet := StandardMaterial3D.new()
	wet.albedo_color = color
	wet.roughness = 0.08
	if color.a < 1.0:
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = wet
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = drop
	multimesh.instance_count = MOST
	custom_aabb = AABB(Vector3(-0.6, low - 0.1, -0.6), Vector3(1.2, 0.4 - low, 1.2))
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_at.resize(MOST)
	_speed.resize(MOST)
	_size.resize(MOST)
	for i: int in MOST:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _ready() -> void:
	set_process(false)


func pour(on: bool) -> void:
	pouring = on
	if on:
		set_process(true)


## One at a time, such as a bite's crumb or a squirt.
func let_go(size: float, way: Vector3, from := Vector3.ZERO) -> void:
	_at[_next] = from
	_speed[_next] = way
	_size[_next] = size
	_next = (_next + 1) % MOST
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	_quiet = maxf(_quiet - delta, 0.0)
	if pouring:
		_due += delta * rate
		while _due > 1.0:
			_due -= 1.0
			let_go(blob * randf_range(0.7, 1.35), push + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread)) * 10.0, Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread)))
	var alive := false
	for i: int in MOST:
		if _size[i] <= 0.0:
			continue
		alive = true
		_speed[i].y -= G * delta
		_at[i] += _speed[i] * delta
		if _at[i].y < floor_y + _size[i] * 0.5 and _speed[i].y < 0.0:
			if _quiet <= 0.0 and landed.is_valid():
				_quiet = 0.1
				landed.call()
			if _size[i] > blob * 0.62 and randf() < 0.5: # Part of it hops up again.
				_speed[i] = Vector3(randf_range(-0.09, 0.09), randf_range(0.18, 0.4), randf_range(-0.09, 0.09))
				_size[i] *= 0.55
			else:
				_size[i] = 0.0
		var wobble := sin(_clock * 17.0 + i * 1.7) * 0.22
		var long := 1.0 + clampf(-_speed[i].y * 0.8, 0.0, 0.9)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(_size[i] * (1.0 + wobble), _size[i] * long * (1.0 - wobble * 0.6), _size[i] * (1.0 + wobble))), _at[i]))
	if not alive and not pouring:
		set_process(false)
