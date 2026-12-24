class_name HauntedInfluence
extends HauntedAtticProp
## An influence machine wired to the lightning rod. Turn the wheel until the
## glass balls glow, then touch the knob. The house feels it.

const FULL := 5

var charge := 0

var _wheel: Node3D
var _balls: Array[StandardMaterial3D] = []
var _hum: AudioStreamPlayer3D
var _light: OmniLight3D
var _spark: MeshInstance3D
var _knob: Interactable
var _speed := 0.0


func _ready() -> void:
	_wheel = pivot(Vector3(0, 1.16, 0))
	_wheel.rotation.x = PI / 2.0
	cylinder(0.27, 0.008, Vector3.ZERO, "#b8d0c8 r0.05 a0.35", _wheel)
	for i: int in 16:
		var angle := TAU * i / 16.0
		var foil := box(Vector3(0.012, 0.011, 0.09), Vector3(sin(angle), 0, cos(angle)) * 0.205, "haunted_brass", _wheel)
		foil.rotation.y = angle
	cylinder(0.025, 0.1, Vector3.ZERO, "haunted_wood", _wheel)
	for i: int in 3:
		var skin := Blocks.paint("#8fa8d8 r0.05").duplicate() as StandardMaterial3D
		skin.emission_enabled = true
		skin.emission = Color("9fb8ff")
		skin.emission_energy_multiplier = 0.0
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		skin.albedo_color.a = 0.75
		_balls.append(skin)
		ball(0.075, Vector3(0.62, 1.55 + i * 0.6, -0.06), "#ffffff").material_override = skin
	_spark = tube([Vector3(-0.44, 1.32, 0.06), Vector3(-0.3, 1.37, 0.09), Vector3(-0.22, 1.29, 0.1), Vector3(-0.08, 1.36, 0.12), Vector3(0.02, 1.3, 0.14)], 0.004, "#dfe8ff g8")
	_spark.hide()
	_light = lamp(Vector3(-0.2, 1.4, 0.3), Color("b8ccff"), 0.0, 7.0)
	_light.visible = false
	_hum = loop("loop_haunted_attic_static", Vector3(0, 1.1, 0), -40.0, 10.0)
	handle("Turn the wheel", Vector3(0.5, 0.4, 0.4), Vector3(0.12, 1.02, 0.12), func(_by: Player) -> void: crank())
	_knob = handle("Touch the brass knob", Vector3(0.18, 0.2, 0.2), Vector3(-0.44, 1.32, 0.06), func(_by: Player) -> void: touch())
	set_process(false)


func crank() -> void:
	charge = mini(charge + 1, FULL)
	_speed = 14.0
	sound("haunted_attic_crank", Vector3(0, 1.0, 0.1), -6.0, 0.9 + charge * 0.06)
	if not _hum.playing:
		_hum.play()
	_hum.volume_db = -34.0 + charge * 4.0
	set_process(true)
	if charge == FULL:
		Captions.say(self, "The hair stands up on your arms.")


func touch() -> void:
	if charge == 0:
		Captions.say(self, "Cold brass. The wheel wants turning.")
		return
	var strength := charge / float(FULL)
	charge = 0
	_hum.volume_db = -60.0
	_spark.show()
	_light.visible = true
	_light.light_energy = 1.0 + 4.0 * strength
	sound("haunted_attic_spark", Vector3(-0.4, 1.3, 0.1), -6.0 + strength * 4.0)
	var fade := create_tween()
	fade.tween_interval(0.07)
	fade.tween_callback(_spark.hide)
	fade.tween_property(_light, ^"light_energy", 0.0, 0.35)
	fade.tween_callback(_light.hide)
	fact("haunted_attic_spark")
	if strength < 1.0:
		return
	fade.tween_interval(0.5)
	fade.tween_callback(sound.bind("haunted_attic_thunder", Vector3(0.6, 3.0, 0), 0.0))
	fade.tween_callback(Captions.say.bind(self, "The sky answers. It has been clear for years."))
	if house() != null:
		house().gutter(global_position, 60.0, 3.0)
		house().tell(&"lightning", {"at": global_position})


func _process(delta: float) -> void:
	_speed *= exp(-delta * 0.8)
	_wheel.rotate_object_local(Vector3.UP, _speed * delta)
	var lit := 0.0
	for i: int in _balls.size():
		var wanted := clampf(charge - i * 1.6, 0.0, 1.8)
		_balls[i].emission_energy_multiplier = lerpf(_balls[i].emission_energy_multiplier, wanted * randf_range(0.8, 1.2), 1.0 - exp(-delta * 6.0))
		lit = maxf(lit, _balls[i].emission_energy_multiplier)
	if _speed < 0.05 and charge == 0 and lit < 0.02:
		_hum.stop()
		set_process(false)
