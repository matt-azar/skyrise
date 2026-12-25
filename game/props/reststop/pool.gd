extends Prop
## The motel's pool, lit from under the water for nobody. A ring drifts on it.

const HALF := Vector3(4.0, 1.5, 2.0)

var on := true

var _water: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _ring: Node3D
var _halo: MeshInstance3D
var _drift := Vector2(1.2, 0.4)
var _way := Vector2(0.03, 0.045)
var _time := 0.0
var _lap: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/reststop/pool.gdshader") as Shader
	_water.set_shader_parameter(&"half_size", HALF)
	var plane := PlaneMesh.new()
	plane.size = Vector2(HALF.x * 2.0, HALF.z * 2.0)
	plane.material = _water
	part(plane, Vector3(0, 0.012, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-2.0, 2.0]:
		_lights.append(lamp(Vector3(x, 0.7, 0), Color("36e0dc"), 1.9, 5.6))
	_ring = pivot(Vector3(1.2, 0.03, 0.4))
	part(RestStopParts.mesh("ring", "Ring"), Vector3.ZERO, _ring)
	_lap = loop("loop_reststop_pool", Vector3.ZERO, -17.0, 13.0)
	_lap.play()
	_handle = handle("", Vector3(0.24, 0.3, 0.14), Vector3(4.9, 1.1, 3.35), func(_player: Player) -> void:
		on = not on
		sound("reststop_toggle", Vector3(4.9, 1.1, 3.3), -6.0, 0.8)
		_show())
	box(Vector3(0.02, 0.05, 0.03), Vector3(4.9, 1.1, 3.4), "#1a1d1e r0.5")
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_water.set_shader_parameter(&"lit", 1.0 if on else 0.0)
	_handle.prompt = "Turn off the pool light" if on else "Turn on the pool light"
	for light: OmniLight3D in _lights:
		light.visible = on


func _process(delta: float) -> void:
	_time += delta
	_drift += _way * delta
	for axis: int in 2:
		var edge := (HALF.x if axis == 0 else HALF.z) - 0.5
		if absf(_drift[axis]) > edge:
			_drift[axis] = clampf(_drift[axis], -edge, edge)
			_way[axis] = -_way[axis]
	_ring.position = Vector3(_drift.x, 0.035 + 0.008 * sin(_time * 1.1), _drift.y)
	_ring.rotation = Vector3(0.02 * sin(_time * 0.9), _time * 0.05, 0.02 * cos(_time * 0.7))
	for i: int in 2:
		_lights[i].light_energy = 1.9 + 0.18 * sin(_time * (1.7 + i * 0.4))
