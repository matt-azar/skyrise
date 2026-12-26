extends Prop
## A mechanic's creeper: lie down on it and roll under the car beside it with W and
## S. It slides along its own -X, `far` meters.

const Pieces := preload("res://game/props/mall/pieces.gd")

@export var far := 1.7
@export var says := ""

var _board: Node3D
var _station: PropStation
var _along := 0.0
var _speed := 0.0
var _look := Vector2.ZERO
var _roll: AudioStreamPlayer3D


func _ready() -> void:
	_board = pivot(Vector3.ZERO)
	part(Pieces.of("creeper", "creeper"), Vector3.ZERO, _board)
	_station = station("Lie down on the creeper", "W and S roll     Mouse  Look     Esc  Get up", Vector3(1.2, 0.35, 0.55), Vector3(0, 0.16, 0), Vector3(0.2, 0.36, 0), Vector3(-0.3, 1.0, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_look += -(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	_station.began.connect(func() -> void:
		_look = Vector2.ZERO
		set_process(true))
	_station.finished.connect(func() -> void: _roll.stop())
	_roll = loop("loop_garage_roll", Vector3.ZERO, -14.0, 8.0, _board)
	Blocks.light_from_probes(self)
	set_process(false)


func _process(delta: float) -> void:
	var using := _station.in_use()
	var wanted := -_station.stick().y * 0.7 if using else -0.9
	_speed = lerpf(_speed, wanted, 1.0 - exp(-4.0 * delta))
	var before := _along
	_along = clampf(_along + _speed * delta, 0.0, far)
	if _along == before:
		_speed = 0.0
	_board.position.x = -_along
	var moving := absf(_along - before) > 0.0005
	if moving != _roll.playing:
		_roll.playing = moving
	if using:
		if before < far * 0.8 and _along >= far * 0.8 and not says.is_empty():
			Captions.say(self, says)
		_look.x = clampf(_look.x, -1.3, 1.3)
		_look.y = clampf(_look.y, -0.9, 0.9)
		var face := Basis(Vector3.UP, _look.x) * Basis.looking_at(Vector3(-0.32, 0.95, 0).rotated(Vector3.BACK, _look.y * -0.7), Vector3(-1, 0, 0))
		_station.aim(global_transform * Transform3D(face, Vector3(-0.42 - _along, 0.21, 0)))
	elif _along <= 0.0:
		set_process(false)
