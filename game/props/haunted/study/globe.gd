class_name HauntedStudyGlobe
extends Prop
## A globe with one country too many. However it is spun, it stops there.

const MIDDLE := Vector3(0, 0.86, 0)
const RADIUS := 0.3
const MERROW := 800.0 / 2048.0 # How far along the map the country lies.

var _ball: Node3D
var _handle: Interactable
var _speed := 0.0
var _count := 0


func _ready() -> void:
	var tilt := pivot(MIDDLE)
	tilt.rotation.z = deg_to_rad(-12.0)
	_ball = pivot(Vector3.ZERO, tilt)
	_ball.rotation.y = 1.0
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2
	mesh.material = HauntedStudy.paint("globe.jpg", 0.4)
	part(mesh, Vector3.ZERO, _ball)
	_handle = handle("Spin the globe", Vector3(0.5, 0.5, 0.5), MIDDLE, func(_player: Player) -> void: spin())
	set_process(false)


func spin() -> void:
	if is_processing(): # Stopped with a finger.
		_speed = minf(_speed, 0.9)
		return
	_speed = randf_range(5.5, 8.0)
	_handle.prompt = "Stop the globe"
	sound("hotel_lib_globe", MIDDLE, -8.0, 0.9)
	set_process(true)


## Where the ball must be turned for the country to face the front.
func _goal() -> float:
	return -MERROW * TAU


func _process(delta: float) -> void:
	_speed *= exp(-0.5 * delta)
	if _speed > 0.8:
		_ball.rotation.y += _speed * delta
		return
	var left := wrapf(_goal() - _ball.rotation.y, 0.0, TAU)
	var pace := clampf(left * 1.1, 0.03, 0.8)
	if left < 0.02:
		_ball.rotation.y = _goal()
		_handle.prompt = "Spin the globe"
		set_process(false)
		Captions.say(self, HauntedStudy.line("globe", _count))
		_count += 1
		fact("haunted_study_globe")
		return
	_ball.rotation.y += pace * delta
