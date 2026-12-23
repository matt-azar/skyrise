extends Prop
## A bubble machine. The bubbles drift out over the cushions.

var running := false

var _wheel: Node3D
var _bubbles: CPUParticles3D
var _motor: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3(0, 0.3, 0.15))
	for i: int in 6:
		var angle := TAU * i / 6.0
		AtticKit.ring(_wheel, 0.026, 0.004, Vector3(cos(angle), sin(angle), 0) * 0.07, "#d9cfb8 r0.4")
	AtticKit.cut(_wheel, AtticKit.disc(0.046), 0.008, Vector3.ZERO, "#c79a3a r0.4")
	AtticKit.fuse(_wheel)
	_bubbles = CPUParticles3D.new()
	_bubbles.position = Vector3(0, 0.32, 0.2)
	_bubbles.amount = 34
	_bubbles.lifetime = 6.0
	_bubbles.direction = Vector3(0, 0.45, 1)
	_bubbles.spread = 20.0
	_bubbles.initial_velocity_min = 0.5
	_bubbles.initial_velocity_max = 1.15
	_bubbles.damping_min = 0.08
	_bubbles.damping_max = 0.16
	_bubbles.gravity = Vector3(0, 0.07, 0)
	_bubbles.scale_amount_min = 0.35
	_bubbles.scale_amount_max = 1.2
	var film := StandardMaterial3D.new()
	film.albedo_color = Color(0.75, 0.9, 1.0, 0.1)
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.roughness = 0.03
	film.metallic_specular = 1.0
	film.rim_enabled = true
	film.rim = 1.0
	film.rim_tint = 0.3
	_bubbles.mesh = Shapes.sphere(Vector3.ONE * 0.07, film, 12)
	_bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubbles.emitting = false
	add_child(_bubbles)
	_motor = loop("loop_tv_attic_motor", Vector3(0, 0.2, 0), -20.0, 8.0)
	_handle = handle("", Vector3(0.34, 0.44, 0.34), Vector3(0, 0.22, 0.02), func(_by: Player) -> void:
		running = not running
		sound("switch", Vector3.UP * 0.2, -8.0)
		_show())
	_show()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Stop the bubbles" if running else "Start the bubbles"
	_bubbles.emitting = running
	if running and not _motor.playing:
		_motor.play.call_deferred()
	elif not running:
		_motor.stop()


func _process(delta: float) -> void:
	if running:
		_wheel.rotate_z(-delta * 1.4)
