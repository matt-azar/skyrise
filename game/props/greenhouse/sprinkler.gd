extends Prop
## A brass lawn sprinkler with a spinning arm.

@export var running := false

var _arm: Node3D
var _sprays: Array[GPUParticles3D] = []
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _speed := 0.0


func _ready() -> void:
	remember()
	_arm = pivot(Vector3(0, 0.15, 0))
	var pieces: Array[Array] = [[Shapes.sphere(Vector3(0.03, 0.026, 0.03), Blocks.material(Ironwork.BRASS), 12), Vector3.ZERO]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(side * 0.09, 0.008, 0), Vector3(side * 0.12, 0.014, side * 0.02)]), 0.005, Blocks.material(Ironwork.BRASS), 7), Vector3.ZERO])
		var spray := Ironwork.puffs(_arm, Vector3(side * 0.12, 0.014, side * 0.02), 55, 0.75, 0.022, Color(0.82, 0.93, 1.0, 0.45))
		var how := spray.process_material as ParticleProcessMaterial
		how.direction = Vector3(side, 1.5, side * 0.5)
		how.spread = 9.0
		how.initial_velocity_min = 2.4
		how.initial_velocity_max = 3.4
		_sprays.append(spray)
	part(Ironwork.join(pieces, "sprinkler arm"), Vector3.ZERO, _arm)
	_hiss = loop("loop_greenhouse_hose", Vector3(0, 0.2, 0), -16.0, 9.0)
	_handle = handle("", Vector3(0.3, 0.24, 0.3), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -10.0, 0.8)
		_run(not running))
	_run(running)


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	_run(bool(state))


func _run(now: bool) -> void:
	running = now
	_handle.prompt = "Turn off the sprinkler" if running else "Turn on the sprinkler"
	for spray: GPUParticles3D in _sprays:
		spray.emitting = running
	if running:
		_hiss.play()
	else:
		_hiss.stop()
	set_process(true)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 5.5 if running else 0.0, delta * 3.0)
	_arm.rotate_y(-_speed * delta)
	if not running and _speed <= 0.0:
		set_process(false)
