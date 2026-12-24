extends Prop
## The rolling ladder on its rail. Push it, or climb it and roll along the top
## shelf. The whole prop moves along its own X, `reach` meters each way.

@export var reach := 3.4

const TOP := 1.0
const PUSH := 2.1

var _home := Vector3.ZERO
var _along := 0.0
var _speed := 0.0
var _height := TOP
var _station: PropStation
var _wheels: AudioStreamPlayer3D
var _by_tin := false
var _tins := 0


func _ready() -> void:
	remember()
	_home = position
	Blocks.light_from_probes(self)
	handle("Push the ladder", Vector3(0.54, 1.1, 0.14), Vector3(0, 1.5, 0.61), _on_push).name = "Push"
	_station = station("Climb the ladder", "", Vector3(0.52, 0.85, 0.18), Vector3(0, 0.5, 0.65), Vector3(0, 2.35, 0.8), Vector3(0, 2.12, 0.0))
	_station.began.connect(_climb)
	_station.finished.connect(func() -> void: sound("step_hard_2", Vector3(0, 0.2, 0.7), -10.0))
	_station.pressed.connect(_on_pressed)
	_wheels = loop("loop_radio_lib_ladder", Vector3(0, 0.1, 0.6), -14.0)
	set_physics_process(false)


func capture() -> Variant:
	return _along


func restore(state: Variant) -> void:
	_along = clampf(float(state), -reach, reach)
	position = _home + basis.x * _along


func _on_push(player: Player) -> void:
	var stood := to_local(player.global_position).x
	var facing := (global_basis.inverse() * -player.camera.global_basis.z).x
	var way := -signf(stood) if absf(stood) > 0.2 else signf(facing)
	_speed = PUSH * (way if way != 0.0 else 1.0)
	_roll()


func _climb() -> void:
	_height = TOP
	_by_tin = false
	_speed = 0.0
	sound("step_hard_1", Vector3(0, 1.2, 0.5), -8.0)
	_tell()
	_look()
	_roll()


func _tell() -> void:
	_station.say_hint("[A] [D]  Roll along     [W] [S]  Up and down     [Space]  " + ("Open the tin" if _by_tin else "Pull one out"))


func _on_pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or event.is_echo() or not _station.is_held():
		return
	if _by_tin:
		sound("radio_lib_knock", Vector3(0, 2.4, 0.2), -8.0)
		Captions.say(self, ["A cracker tin. Inside, a key tag marked IVY. No key.", "One cracker. It is fresh.", "The tag, again. Now there is a key's shape in the dust."][_tins % 3])
		_tins += 1
		fact("radio.ladder_tin")
		return
	var from := to_global(Vector3(0, 0, 0.18))
	var best: Node3D = null
	for shelf: Node3D in get_tree().get_nodes_in_group(&"radio_record_shelves"):
		if best == null or shelf.global_position.distance_to(from) < best.global_position.distance_to(from):
			best = shelf
	if best != null:
		best.call(&"pull_at", best.to_local(from) + Vector3.UP * (2.05 if _height > 0.45 else 1.7))


func _roll() -> void:
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var climbing := _station.in_use()
	if climbing:
		var stick := _station.stick()
		_speed = lerpf(_speed, stick.x * 1.5, 1.0 - exp(-3.5 * delta))
		_height = clampf(_height - stick.y * delta * 0.9, 0.0, 1.35)
	else:
		_speed = move_toward(_speed, 0.0, delta * 0.75)
	var was := _along
	_along += _speed * delta
	if absf(_along) > reach:
		_along = clampf(_along, -reach, reach)
		if absf(_speed) > 0.4:
			sound("radio_lib_stop", Vector3(0, 2.2, 0.2), -10.0 + minf(absf(_speed), 2.0) * 3.0)
		_speed *= -0.12
	var moved := _along - was
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and not climbing and moved != 0.0:
		var there := to_local(player.global_position)
		if there.z < 1.05 and there.z > -0.2 and absf(there.x - moved) < 0.62 and signf(there.x) == signf(moved):
			_along = was
			_speed = 0.0
			moved = 0.0
	position = _home + basis.x * _along
	if climbing and moved != 0.0 and _station.player != null:
		_station.player.carry(global_basis.x * moved)
	if climbing:
		_look()
		var near := absf(_along - reach * 0.72) < 0.3 and _height > 1.05
		if near != _by_tin:
			_by_tin = near
			_tell()
	var loud := clampf(absf(_speed) / PUSH, 0.0, 1.0)
	if loud > 0.03:
		if not _wheels.playing:
			_wheels.play()
		_wheels.volume_db = linear_to_db(loud) - 5.0
		_wheels.pitch_scale = 0.6 + loud * 0.5
	elif _wheels.playing:
		_wheels.stop()
	if not climbing and _speed == 0.0:
		_wheels.stop()
		set_physics_process(false)


func _look() -> void:
	var eye := to_global(Vector3(0, 1.35 + _height, 0.8))
	var focus := to_global(Vector3(0, 1.1 + _height * 1.05, 0.0))
	_station.aim(Transform3D(Basis.looking_at(focus - eye), eye))
