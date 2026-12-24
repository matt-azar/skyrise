extends Prop
## The street doors. They are locked, but they rattle, and there is a street to
## look at. Faces into the hall. The glass behind belongs to the wall.

const LEAF := Vector2(1.34, 2.36)
const LOOK := Vector2(1.0, 0.45)

var _station: PropStation
var _leaves: Array[Node3D] = []
var _look := Vector2.ZERO
var _lean := 0.0
var _side := 0.7
var _tries := 0


func _ready() -> void:
	box(Vector3(5.6, 0.09, 0.07), Vector3(0, LEAF.y + 0.055, 0), Lobby.BRASS_DARK)
	box(Vector3(5.6, 0.03, 0.16), Vector3(0, 0.015, 0.05), Lobby.BRASS_DARK)
	Lobby.merge(self)
	for i: int in 4:
		var leaf := pivot(Vector3((i - 1.5) * (LEAF.x + 0.02), 0, 0))
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.07, LEAF.y, 0.045), Vector3(side * (LEAF.x / 2.0 - 0.035), LEAF.y / 2.0, 0), Lobby.BRASS_DARK, leaf)
		box(Vector3(LEAF.x, 0.24, 0.045), Vector3(0, 0.12, 0), Lobby.BRASS_DARK, leaf)
		box(Vector3(LEAF.x, 0.08, 0.045), Vector3(0, LEAF.y - 0.04, 0), Lobby.BRASS_DARK, leaf)
		var edge := (1.0 if i % 2 == 0 else -1.0) * (LEAF.x / 2.0 - 0.09)
		tube([Vector3(edge, 0.82, 0.02), Vector3(edge, 0.82, 0.085), Vector3(edge, 0.86, 0.1), Vector3(edge, 1.34, 0.1), Vector3(edge, 1.38, 0.085), Vector3(edge, 1.38, 0.02)], 0.014, Lobby.BRASS, leaf)
		box(Vector3(LEAF.x - 0.16, 0.05, 0.03), Vector3(0, 1.02, 0.03), Lobby.BRASS, leaf)
		Lobby.merge(leaf)
		_leaves.append(leaf)
	_station = station("Try the doors", "[Space]  Try again      [Mouse]  Look around      [Esc]  Step back",
			Vector3(5.5, 1.9, 0.12), Vector3(0, 1.2, 0.08), Vector3(_side, 1.6, 0.5), Vector3(_side, 1.5, -4))
	_station.began.connect(func() -> void:
		var stood := to_local(_station.player.global_position).x
		_side = _leaves[clampi(roundi(stood / (LEAF.x + 0.02) + 1.5), 0, 3)].position.x
		_look = Vector2.ZERO
		_lean = 0.0
		set_process(true)
		rattle())
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_look -= (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
			_look = _look.clamp(-LOOK, LOOK)
		elif event.is_action_pressed(&"fire") and not event.is_echo():
			rattle())
	set_process(false)


func rattle() -> void:
	sound("doors_rattle", Vector3(_side, 1.1, 0), -3.0, randf_range(0.95, 1.05))
	for leaf: Node3D in _leaves:
		if absf(leaf.position.x - _side) > 0.1:
			continue
		var shake := create_tween()
		for at: float in [0.012, 0.0, 0.01, 0.0, 0.0, 0.007, 0.0]:
			shake.tween_property(leaf, "position:z", at, 0.07)
	var said: Array = Lobby.data().street
	Captions.say(self, said[_tries % said.size()])
	_tries += 1


## Leans toward the glass, then looks where the mouse goes.
func _process(delta: float) -> void:
	_look.x = clampf(_look.x - _station.stick().x * delta, -LOOK.x, LOOK.x)
	_lean = move_toward(_lean, 1.0, delta / 1.8)
	var eye := Vector3(_side, 1.6, lerpf(0.55, -0.02, smoothstep(0.25, 1.0, _lean)))
	_station.aim(global_transform * Transform3D(Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, -0.03 + _look.y), eye))
