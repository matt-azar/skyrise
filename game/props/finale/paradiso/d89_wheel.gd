class_name D89Wheel
extends Prop
## A small wheel on a larger one: the third epicycle, on which the old astronomers let Venus turn.
## Spun by hand, the light on the small wheel draws the rose of five petals that the planet draws
## round the earth in eight years.

const LONG := TAU * 8.0 ## The figure closes after eight turns, in which the small wheel makes thirteen.
const HUB := Vector3(0, 1.62, 0)
const LARGE := 0.42
const LITTLE := 0.17

var angle := 0.0
var speed := 0.0

var _wheel: Node3D
var _little: Node3D
var _light: FinaleSouls
var _paint: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _shown := 0.0
var _began := 0.0


func _ready() -> void:
	var metal := D89Hall.of(self).metal()
	part(D89Hall.mesh("d89_things", "plinth"), Vector3.ZERO).material_override = metal
	part(D89Hall.mesh("d89_things", "fork"), Vector3(0, 1.0, 0)).material_override = metal
	_wheel = pivot(HUB)
	part(D89Hall.mesh("d89_things", "wheel"), Vector3.ZERO, _wheel).material_override = metal
	_little = pivot(HUB)
	part(D89Hall.mesh("d89_things", "little"), Vector3.ZERO, _little).material_override = metal
	_light = FinaleSouls.one(HUB, Color("#ffd58a"), 0.24)
	_light.value(&"drift", 0.0)
	_light.roam(HUB, 2.0)
	add_child(_light)
	var line := MeshInstance3D.new()
	line.mesh = D89Dance._strip(900)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/finale/paradiso/d89_curve.gdshader")
	_paint.set_shader_parameter(&"big", LARGE)
	_paint.set_shader_parameter(&"small", LITTLE)
	line.material_override = _paint
	line.position = HUB + Vector3(0, 0, 0.055)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.custom_aabb = AABB(Vector3.ONE * -0.8, Vector3.ONE * 1.6)
	add_child(line)
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.7, 2.1, 0.5)
	solid.shape = shape
	solid.position.y = 1.05
	add_child(solid)
	_hum = loop("loop_d89_spin", HUB, -60.0, 16.0)
	handle("Spin", Vector3(1.2, 1.2, 0.6), HUB, func(_player: Player) -> void: spin())
	_place()


func spin() -> void:
	if speed < 0.4: # A new figure.
		_began = angle
	speed = minf(speed + 6.5, 11.0)
	sound("d89_tick", HUB, -4.0)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if speed > 0.05 else 0.35 if angle > 0.0 else 0.0, delta * 0.4)
	_paint.set_shader_parameter(&"shown", _shown)
	if speed <= 0.0:
		return
	speed = maxf(speed - delta * (0.28 + speed * 0.085), 0.0)
	angle += speed * delta
	_hum.volume_db = linear_to_db(clampf(speed / 9.0, 0.001, 1.0)) - 8.0
	_hum.pitch_scale = 0.6 + speed * 0.07
	if speed > 0.0 and not _hum.playing:
		_hum.play()
	elif speed <= 0.0:
		_hum.stop()
	_place()


func _place() -> void:
	_wheel.rotation.z = angle
	var rim := Vector3(cos(angle), sin(angle), 0) * LARGE
	_little.position = HUB + rim + Vector3(0, 0, 0.045)
	var turn := angle * 13.0 / 8.0
	_little.rotation.z = turn
	_light.put(0, HUB + rim + Vector3(cos(turn), sin(turn), 0) * LITTLE + Vector3(0, 0, 0.06))
	_paint.set_shader_parameter(&"from", maxf(_began, angle - LONG))
	_paint.set_shader_parameter(&"to", angle)
