class_name InfernoKitchen
extends Prop
## The kitchen's doors on B12, and the bell for the waiters. The doors give a little and swing back.
## A ring puts out the light behind their windows for a while. The origin is in the wall, on the floor.

const WIDE := 0.98
const HIGH := 2.45
const WOOD := "inferno_b12_walnut"
const BRASS := "#b08a45 r0.3 m0.85"
const GIVES := 7.0 ## Degrees.
const DARK := 4.5 ## Seconds.
const BELL := Vector3(1.95, 0.99, 0.62)

var rings := 0

var _leaves: Array[Node3D] = []
var _swing: Array[float] = [0.0, 0.0]
var _speed: Array[float] = [0.0, 0.0]
var _glass: ShaderMaterial
var _light := 1.0
var _wait := 0.0


func _ready() -> void:
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/inferno/b12_window.gdshader") as Shader
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var leaf := pivot(Vector3(side * (WIDE + 0.01), 0, 0.03))
		var middle := -side * WIDE * 0.5
		_leaves.append(leaf)
		box(Vector3(WIDE, HIGH, 0.045), Vector3(middle, 0.01 + HIGH * 0.5, 0), WOOD, leaf)
		var pane := QuadMesh.new()
		pane.size = Vector2(0.56, 0.56)
		pane.material = _glass
		part(pane, Vector3(middle, 1.70, 0.027), leaf)
		var ring: Array[Vector3] = []
		for k: int in 33:
			ring.append(Vector3(cos(TAU * k / 32.0) * 0.262, sin(TAU * k / 32.0) * 0.262, 0))
		var rim := tube(ring, 0.022, BRASS, leaf)
		rim.position = Vector3(middle, 1.70, 0.026)
		box(Vector3(WIDE - 0.06, 0.32, 0.006), Vector3(middle, 0.19, 0.025), BRASS, leaf)
		box(Vector3(0.1, 0.42, 0.006), Vector3(-side * (WIDE - 0.09), 1.18, 0.025), BRASS, leaf)
		handle("Push", Vector3(WIDE, 1.5, 0.12), Vector3(middle, 1.2, 0.02), func(_player: Player) -> void: _push(i), leaf)
	handle("Ring", Vector3(0.2, 0.2, 0.2), BELL + Vector3(0, 0.05, 0), func(_player: Player) -> void: _ring())


func _push(leaf: int) -> void:
	_speed[leaf] = 70.0
	sound("inferno_b12_door", Vector3(0, 1.2, 0.1), -8.0)


func _ring() -> void:
	rings += 1
	sound("inferno_b12_bell", BELL, -12.0)
	_wait = 1.1 + DARK


func _process(delta: float) -> void:
	if absi(FloorManager.containing(self).level - InfernoRain.LEVEL) > 0:
		return
	for i: int in 2:
		if _swing[i] == 0.0 and _speed[i] == 0.0:
			continue
		_speed[i] += (-_swing[i] * 90.0 - _speed[i] * 4.2) * delta
		_swing[i] = clampf(_swing[i] + _speed[i] * delta, -GIVES, GIVES)
		if absf(_swing[i]) < 0.02 and absf(_speed[i]) < 0.2:
			_swing[i] = 0.0
			_speed[i] = 0.0
		_leaves[i].rotation.y = deg_to_rad(_swing[i] * (1.0 if i == 0 else -1.0))
	_wait = maxf(_wait - delta, 0.0)
	var wanted := 0.0 if _wait > 0.0 and _wait < DARK else 1.0
	if _light != wanted:
		_light = move_toward(_light, wanted, delta * 1.6)
		_glass.set_shader_parameter(&"light", _light)
