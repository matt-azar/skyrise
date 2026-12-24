class_name RomeBrutusExhalations
extends Prop
## "The exhalations, whizzing in the air": every so often one goes over the orchard and
## lights everything under it for two seconds. Its origin is the middle of the orchard.

const GROUP := &"rome_brutus_exhalations"
const HIGH := 3.15
const SPAN := 8.0
const SECONDS := 2.1
const BRIGHT := 3.4

var _head: Node3D
var _light: OmniLight3D
var _glow: ShaderMaterial
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _part := 1.0
var _wait := 6.0


static func of(node: Node) -> RomeBrutusExhalations:
	return node.get_tree().get_first_node_in_group(GROUP) as RomeBrutusExhalations


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_head = pivot(Vector3(0, HIGH, 0))
	var card := QuadMesh.new()
	card.size = Vector2(3.4, 0.34)
	card.center_offset = Vector3(-1.6, 0, 0)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://game/props/rome/brutus_exhalation.gdshader") as Shader
	card.material = _glow
	for tilt: float in [PI / 2.0, 0.0]: # Seen from below and from the side.
		var tail := part(card, Vector3.ZERO, _head)
		tail.rotation.x = tilt
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = lamp(Vector3(0, -0.25, 0), Color("dfe9ff"), 0.0, 9.0, _head)
	_light.omni_attenuation = 0.8
	_light.shadow_enabled = true
	_light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	_light.shadow_bias = 0.08
	_head.visible = false


func is_over() -> bool:
	return _part >= 1.0


## Sends one over, crossing near `over`, a point from the middle of the orchard.
func whizz(over := Vector3.ZERO) -> void:
	if not is_over():
		return
	var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	_from = Vector3(over.x, HIGH, over.z) - way * SPAN * 0.5
	_to = _from + way * SPAN
	for end: int in 2: # Keep it out of doors.
		var point := _from if end == 0 else _to
		point.x = clampf(point.x, -5.6, 5.6)
		point.z = clampf(point.z, -4.6, 6.2)
		if end == 0:
			_from = point
		else:
			_to = point
	_part = 0.0
	_head.position = _from
	_head.rotation.y = atan2(-(_to - _from).z, (_to - _from).x)
	_head.visible = true
	sound("rome_brutus_whizz", over + Vector3.UP * HIGH, -9.0, randf_range(0.88, 1.12))


## How far over it has gone, from 0 to 1.
func progress() -> float:
	return _part


## How brightly it lights things now, from 0 to 1.
func brightness() -> float:
	return 0.0 if is_over() else pow(sin(PI * _part), 1.4)


func light_at() -> Vector3:
	return _head.global_position


func _process(delta: float) -> void:
	if is_over():
		_wait -= delta
		if _wait <= 0.0:
			var rome := Rome.of(self)
			_wait = randf_range(9.0, 19.0) / (0.5 + (rome.storm if rome != null else 0.7))
			if RomeBrutusModels.player_near(self, 12.0):
				whizz(Vector3(randf_range(-3, 3), 0, randf_range(-3, 4)))
		return
	_part = minf(_part + delta / SECONDS, 1.0)
	_head.position = _from.lerp(_to, _part) + Vector3.UP * sin(_part * PI) * 0.12
	_light.light_energy = brightness() * BRIGHT
	_glow.set_shader_parameter(&"bright", minf(1.0, brightness() * 2.0))
	if is_over():
		_head.visible = false
