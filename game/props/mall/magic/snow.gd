extends Prop
## A snow machine. It snows on the whole grotto, gently.

const Kit := preload("res://game/props/mall/magic/kit.gd")

## The room it snows in, from the machine: middle of the ceiling and half sizes.
@export var over := Vector3(4.6, 3.6, 3.0)
@export var reach := Vector3(5.0, 0.05, 2.9)

var running := false

var _flakes: CPUParticles3D
var _hum: AudioStreamPlayer3D
var _handle: Interactable
var _fan: Node3D


func _ready() -> void:
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 0.6, 0))
	_flakes = CPUParticles3D.new()
	var flake := QuadMesh.new()
	flake.size = Vector2(0.021, 0.021)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color("eef4ff")
	material.albedo_texture = _soft()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake.material = material
	_flakes.mesh = flake
	_flakes.amount = 420
	_flakes.lifetime = 8.5
	_flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flakes.emission_box_extents = reach
	_flakes.position = over
	_flakes.direction = Vector3.DOWN
	_flakes.spread = 25.0
	_flakes.gravity = Vector3.ZERO
	_flakes.initial_velocity_min = 0.36
	_flakes.initial_velocity_max = 0.46
	_flakes.scale_amount_min = 0.45
	_flakes.emitting = false
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)
	_fan = pivot(Vector3(0, 0.66, 0.24))
	var blades := Kit.Join.new()
	for i: int in 5:
		blades.box(Vector3(0.05, 0.13, 0.006), Vector3(sin(TAU * i / 5.0), cos(TAU * i / 5.0), 0) * 0.075, "#c8ccd4 r0.4 m0.5", Vector3(0.5, 0, -TAU * i / 5.0))
	blades.cylinder(0.026, 0.03, Vector3.ZERO, "#1d1f24 r0.4", Vector3(PI / 2.0, 0, 0))
	part(blades.done(), Vector3.ZERO, _fan)
	_hum = loop("loop_mall_magic_snow", Vector3(0, 0.7, 0), -18.0, 10.0)
	_handle = handle("Make it snow", Vector3(0.7, 0.9, 0.6), Vector3(0, 0.5, 0.02), func(_player: Player) -> void: _switch())
	set_process(false)


func waved(_player: Player) -> void:
	_switch()


func _switch() -> void:
	running = not running
	_handle.prompt = "Stop the snow" if running else "Make it snow"
	sound("switch", Vector3(0, 0.7, 0.2), -8.0)
	_flakes.emitting = running
	set_process(running)
	if running:
		_hum.play()
	else:
		_hum.stop()


func _process(delta: float) -> void:
	_fan.rotation.z += delta * 14.0


static func _soft() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 32
	picture.height = 32
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	return picture
