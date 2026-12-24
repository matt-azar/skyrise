extends Prop
## The rolling ladder on the south wall. Push it, or climb it and ride along the
## top shelf. It moves along its own X, `reach` meters each way.

@export var reach := 4.5

const LOW := 0.9
const PUSH := 1.9

var _home := Vector3.ZERO
var _along := 0.0
var _speed := 0.0
var _height := LOW
var _station: PropStation
var _wheels: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_home = position
	handle("Push the ladder", Vector3(0.54, 1.0, 0.14), Vector3(0, 1.55, 0.65), _on_push).name = "Push"
	_station = station("Climb the ladder", "[A] [D]  Roll along     [W] [S]  Up and down     [Space]  Read a label",
			Vector3(0.52, 0.85, 0.18), Vector3(0, 0.5, 0.7), Vector3(0, 2.3, 0.85), Vector3(0, 2.0, 0.0))
	_station.began.connect(func() -> void:
		_height = LOW
		_speed = 0.0
		sound("step_hard_1", Vector3(0, 1.2, 0.5), -8.0)
		_look()
		set_physics_process(true))
	_station.finished.connect(func() -> void: sound.call_deferred("step_hard_2", Vector3(0, 0.2, 0.7), -10.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held():
			sound("security_tapes_slide", Vector3(0, 2.0, 0.2), -10.0)
			var high: Array = SecurityTapes.data().high
			Captions.say(self, String(high[posmod(roundi(_along), high.size())])))
	_wheels = loop("loop_security_tapes_ladder", Vector3(0, 0.1, 0.6), -14.0)
	set_physics_process(false)


func capture() -> Dictionary:
	return {"along": _along}


func restore(state: Dictionary) -> void:
	_along = clampf(float(state.get("along", 0.0)), -reach, reach)
	position = _home + basis.x * _along


func _on_push(player: Player) -> void:
	var stood := to_local(player.global_position).x
	var facing := (global_basis.inverse() * -player.camera.global_basis.z).x
	var way := -signf(stood) if absf(stood) > 0.2 else signf(facing)
	_speed = PUSH * (way if way != 0.0 else 1.0)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var climbing := _station.in_use()
	if climbing:
		var stick := _station.stick()
		_speed = lerpf(_speed, stick.x * 1.4, 1.0 - exp(-3.5 * delta))
		_height = clampf(_height - stick.y * delta * 0.9, 0.0, 1.3)
	else:
		_speed = move_toward(_speed, 0.0, delta * 0.75)
	var was := _along
	_along += _speed * delta
	if absf(_along) > reach:
		_along = clampf(_along, -reach, reach)
		if absf(_speed) > 0.4:
			sound("security_tapes_stop", Vector3(0, 2.2, 0.2), -8.0)
		_speed *= -0.12
	var moved := _along - was
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and not climbing and moved != 0.0: # It stops short of toes.
		var there := to_local(player.global_position)
		if there.z < 1.1 and there.z > -0.2 and absf(there.x - moved) < 0.62 and signf(there.x) == signf(moved):
			_along = was
			_speed = 0.0
	position = _home + basis.x * _along
	if climbing:
		_station.player.carry(global_basis.x * (_along - was))
		_look()
	var loud := clampf(absf(_speed) / PUSH, 0.0, 1.0)
	if loud > 0.03:
		if not _wheels.playing:
			_wheels.play()
		_wheels.volume_db = linear_to_db(loud) - 5.0
		_wheels.pitch_scale = 0.6 + loud * 0.5
	else:
		_wheels.stop()
	if not climbing and _speed == 0.0:
		set_physics_process(false)


func _look() -> void:
	var eye := to_global(Vector3(0, 1.3 + _height, 0.86))
	_station.aim(Transform3D(Basis.looking_at(to_global(Vector3(0, 1.0 + _height * 1.05, 0.0)) - eye), eye))
