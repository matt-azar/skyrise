class_name LabLifeBall
extends LabLife
## Specimen 9's ball. It rolls when it is pushed, by either of you. The origin is
## the middle of the habitat, as for LabLifeNine.

const RADIUS := 0.09
const START := Vector2(-0.9, -0.55)

var at := START
var speed := Vector2.ZERO

var _ball: Node3D
var _handle: Interactable
var _quiet := 0.0


func _ready() -> void:
	add_to_group(&"lab_life_ball")
	remember()
	_ball = pivot(Vector3.ZERO)
	part(Shapes.sphere(Vector3.ONE * RADIUS * 2.0, Blocks.material("#b5412f r0.55"), 20), Vector3.ZERO, _ball)
	for turn: int in 2: # Two painted bands, so that it is seen to roll.
		var band: Array[Vector3] = []
		for step: int in 25:
			var angle := TAU * step / 24.0
			band.append(Vector3(cos(angle), sin(angle), 0).rotated(Vector3.UP, turn * PI / 2.0) * (RADIUS - 0.0005))
		tube(band, 0.0035, "#ece4cf r0.6", _ball)
	_handle = handle("Roll the ball", Vector3.ONE * 0.24, Vector3.ZERO, func(player: Player) -> void:
		var way := -player.camera.global_basis.z
		var local := global_basis.inverse() * way
		push(Vector2(local.x, local.z).normalized() * 2.1))
	set_process(false)
	_show()


func capture() -> Variant:
	return [at.x, at.y]


func restore(state: Variant) -> void:
	at = Vector2(float(state[0]), float(state[1]))
	_show()


func push(by: Vector2) -> void:
	speed += by
	noise("lab_life_ball", _ball.position, -10.0, randf_range(0.9, 1.1), 0.6)
	set_process(true)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var move := speed * delta
	at += move
	if move.length() > 0.0:
		_ball.rotate(Vector3(move.y, 0, -move.x).normalized(), move.length() / RADIUS)
	speed = speed.move_toward(Vector2.ZERO, delta * 0.55) * (1.0 - delta * 0.35)
	_quiet -= delta
	var edge := LabLifeNine.HALF - Vector2.ONE * (RADIUS + 0.08)
	for axis: int in 2:
		if absf(at[axis]) > edge[axis]:
			at[axis] = signf(at[axis]) * edge[axis]
			speed[axis] *= -0.6
			_bump()
	for block: Vector3 in LabLifeNine.IN_THE_WAY + [Vector3(LabLifeNine.TENT_MIDDLE.x, LabLifeNine.TENT_MIDDLE.y, 0.72)]:
		var off := at - Vector2(block.x, block.y)
		if off.length() < block.z + RADIUS:
			at = Vector2(block.x, block.y) + off.normalized() * (block.z + RADIUS)
			speed = speed.bounce(off.normalized()) * 0.6
			_bump()
	_show()
	if speed.length() < 0.01:
		set_process(false)


func _bump() -> void:
	if _quiet <= 0.0 and speed.length() > 0.2:
		_quiet = 0.2
		sound("lab_life_ball", _ball.position, -14.0, 1.2)


func _show() -> void:
	_ball.position = Vector3(at.x, RADIUS + 0.015, at.y)
	_handle.position = _ball.position
