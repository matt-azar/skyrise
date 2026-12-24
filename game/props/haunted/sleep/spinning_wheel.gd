class_name HauntedSpinningWheel
extends HauntedSleep
## A spinning wheel. Give it a push and it runs down slowly. The spindle is
## sharp, as is traditional.

const PRICKED: Array[String] = ["A drop of blood, and then a hundred years. It felt like about a second.", "Another hundred years. The dust is no deeper. Somebody has been in.", "You know better by now. That makes three hundred."]

var _wheel: Node3D
var _flyer: Node3D
var _noise: AudioStreamPlayer3D
var _speed := 0.0
var _pricks := 0
var _shade: HauntedSleepShade


func _ready() -> void:
	const HUB := Vector3(0, 0.62, -0.2)
	_wheel = pivot(HUB)
	var round := pivot(Vector3.ZERO, _wheel)
	round.rotation.z = PI / 2.0
	lathe([Vector2(0.27, -0.022), Vector2(0.31, -0.022), Vector2(0.318, -0.01), Vector2(0.31, 0), Vector2(0.318, 0.01), Vector2(0.31, 0.022), Vector2(0.27, 0.022), Vector2(0.27, -0.022)] as Array[Vector2], Vector3.ZERO, "haunted_wood", round)
	for i: int in 10:
		var spoke := pivot(Vector3.ZERO, round)
		spoke.rotation = Vector3(PI / 2.0, 0, TAU * i / 10.0)
		spoke.basis = Basis(Vector3.UP, TAU * i / 10.0) * Basis(Vector3.RIGHT, PI / 2.0)
		lathe([Vector2(0.007, 0.03), Vector2(0.012, 0.08), Vector2(0.006, 0.1), Vector2(0.013, 0.16), Vector2(0.006, 0.2), Vector2(0.008, 0.275)] as Array[Vector2], Vector3.ZERO, "haunted_wood", spoke)
	lathe([Vector2(0, -0.045), Vector2(0.03, -0.045), Vector2(0.045, 0), Vector2(0.03, 0.045), Vector2(0, 0.045)] as Array[Vector2], Vector3.ZERO, "haunted_wood", round)
	fuse(_wheel)
	_flyer = pivot(Vector3(0, 0.86, 0.26))
	var bobbin := pivot(Vector3.ZERO, _flyer)
	bobbin.rotation.z = PI / 2.0
	lathe([Vector2(0.03, -0.06), Vector2(0.03, -0.054), Vector2(0.012, -0.05), Vector2(0.024, 0), Vector2(0.012, 0.05), Vector2(0.03, 0.054), Vector2(0.03, 0.06), Vector2(0, 0.06)] as Array[Vector2], Vector3.ZERO, "#b8ac94 r1", bobbin)
	tube([Vector3(-0.07, 0.045, 0), Vector3(0.06, 0.045, 0), Vector3(0.075, 0, 0), Vector3(0.06, -0.045, 0), Vector3(-0.07, -0.045, 0)] as Array[Vector3], 0.005, "haunted_wood", _flyer)
	tube([Vector3(-0.1, 0, 0), Vector3(-0.16, 0, 0)] as Array[Vector3], 0.0025, "haunted_iron", _flyer)
	fuse(_flyer)
	_noise = loop("loop_haunted_sleep_wheel", HUB, -14.0, 9.0)
	_shade = HauntedSleepShade.over(self)
	handle("Spin the wheel", Vector3(0.16, 0.6, 0.62), HUB, func(_player: Player) -> void:
		_speed = minf(_speed + 5.0, 11.0)
		set_process(true)
		if not _noise.playing:
			_noise.play())
	handle("Touch the spindle", Vector3(0.22, 0.14, 0.16), Vector3(-0.08, 0.88, 0.26), _on_pricked)
	set_process(false)


func _process(delta: float) -> void:
	_wheel.rotate_x(_speed * delta)
	_flyer.rotate_x(_speed * 6.0 * delta)
	_noise.pitch_scale = clampf(_speed / 6.0, 0.35, 1.6)
	_noise.volume_db = lerpf(-34.0, -12.0, clampf(_speed / 6.0, 0.0, 1.0))
	_speed = _speed * exp(-delta * 0.22) - delta * 0.12
	if _speed <= 0.0:
		_speed = 0.0
		_noise.stop()
		set_process(false)


func _on_pricked(_player: Player) -> void:
	sound(A + "prick", Vector3(0, 0.9, 0.26), -8.0)
	_shade.to(1.3, 1.4)
	_speed = 11.0
	set_process(true)
	if not await pause(3.0):
		return
	_shade.to(0.0, 1.6)
	say_next(PRICKED, _pricks)
	_pricks += 1
	if house() != null:
		house().tell(&"pricked")
