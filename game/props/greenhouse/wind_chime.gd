extends GreenhouseLiving
## A chime of glass and bamboo. Its origin is under its lowest leaf, 0.78 m
## below the hook. It sounds when touched and, very seldom, by itself.

## The cord above the ring, up to a beam.
@export var cord := 0.12

const RING := 0.66
const PIPES := 8
const NOTES: Array[int] = [0, 3, 5, 7, 10, 12, 15, 17]

var _top: Node3D
var _pipes: Array[Node3D] = []
var _clapper: Node3D
var _force := 0.0
var _time := 0.0
var _next := 0.0
var _way := Vector3.FORWARD
var _calm := 0.0


func _ready() -> void:
	tube([Vector3(0, RING + 0.12, 0), Vector3(0, RING + 0.12 + cord, 0)], 0.0025, "#8a7a5a r0.9")
	_top = pivot(Vector3(0, RING + 0.12, 0))
	for i: int in 3:
		var way := Vector3(sin(i * TAU / 3), 0, cos(i * TAU / 3)) * 0.085
		tube([Vector3.ZERO, way + Vector3(0, -0.115, 0)], 0.0014, "#8a7a5a r0.9", _top)
	lathe([Vector2(0, -0.13), Vector2(0.092, -0.13), Vector2(0.1, -0.122), Vector2(0.092, -0.114), Vector2(0, -0.11)], Vector3.ZERO, "#4a3120 r0.6", _top)
	for i: int in PIPES:
		var angle := TAU * i / PIPES
		var pipe := pivot(Vector3(sin(angle) * 0.076, -0.13, cos(angle) * 0.076), _top)
		var long := 0.36 - i * 0.022
		tube([Vector3.ZERO, Vector3(0, -0.055, 0)], 0.0011, "#c9b98a r0.9", pipe)
		if i % 2:
			lathe([Vector2(0.0085, 0), Vector2(0.0115, 0), Vector2(0.0115, long), Vector2(0.0085, long), Vector2(0.0085, 0)], Vector3(0, -0.045 - long, 0), "#a8d8cc r0.05 a0.45", pipe)
			for end: float in [0.0, long]:
				part(Shapes.lathe(PackedVector2Array([Vector2(0.0118, end - 0.003), Vector2(0.013, end), Vector2(0.0118, end + 0.003)]), Blocks.material("#dff4ee r0.1 g0.25")), Vector3(0, -0.045 - long, 0), pipe)
		else:
			lathe([Vector2(0.006, 0.012), Vector2(0.011, 0), Vector2(0.0145, 0.012), Vector2(0.0135, 0.1), Vector2(0.0155, 0.106), Vector2(0.0135, 0.112), Vector2(0.0135, long - 0.004), Vector2(0.011, long), Vector2(0, long)],
					Vector3(0, -0.045 - long, 0), "#c2a058 r0.55" if i % 4 else "#ab8544 r0.55", pipe)
		_pipes.append(pipe)
	_clapper = pivot(Vector3(0, -0.13, 0), _top)
	tube([Vector3.ZERO, Vector3(0, -0.46, 0)], 0.0011, "#c9b98a r0.9", _clapper)
	lathe([Vector2(0, -0.012), Vector2(0.03, -0.012), Vector2(0.034, 0), Vector2(0.03, 0.012), Vector2(0, 0.012)], Vector3(0, -0.24, 0), "#4a3120 r0.6", _clapper)
	var leaf := Flora.new(1)
	leaf.leaf(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, -0.45, 0)), 0.19, 0.06, 14.0, Color("b0693c"), Color("6fa08c"), [0.1, 0.8, 1.0, 0.75, 0.4, 0.0], 14.0, 0.0)
	part(leaf.mesh(Flora.material(0.7)), Vector3.ZERO, _clapper)
	handle("Touch the chime", Vector3(0.24, 0.6, 0.24), Vector3(0, 0.38, 0), func(player: Player) -> void:
		var push := global_basis.inverse() * -player.camera.global_basis.z
		stir(1.0, push))
	_calm = randf_range(70.0, 260.0)
	every(1.0, _listen)
	set_process(false)


## Sets it swinging. A force of 1 is a hand, and less is a breath of air.
func stir(force: float, push := Vector3.FORWARD) -> void:
	_force = maxf(_force, force)
	_way = Vector3(push.x, 0, push.z).normalized()
	_time = 0.0
	_next = 0.05
	set_process(true)


func _listen() -> void:
	if away() > 11.0:
		return
	_calm -= 1.0
	if _calm <= 0.0:
		_calm = randf_range(120.0, 400.0)
		stir(0.32, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))


func _process(delta: float) -> void:
	_time += delta
	_force *= exp(-delta * 0.62)
	var axis := Vector3.UP.cross(_way).normalized()
	_clapper.basis = Basis(axis, sin(_time * 5.2) * 0.2 * _force) * Basis(Vector3.UP, _time * 0.5 * _force)
	_top.basis = Basis(axis, sin(_time * 2.6) * 0.07 * _force)
	for i: int in PIPES:
		_pipes[i].basis = Basis(axis.rotated(Vector3.UP, sin(i * 2.0) * 0.5), sin(_time * (5.6 + i * 0.35) + i) * 0.13 * _force)
	_next -= delta
	if _next <= 0.0 and _force > 0.09:
		var i := randi_range(0, PIPES - 1)
		var pitch := pow(2.0, (NOTES[i] - 12) / 12.0)
		sound("greenhouse_chime_glass" if i % 2 else "greenhouse_chime_bamboo", Vector3(0, 0.4, 0), -17.0 + 9.0 * _force, pitch * (1.0 if i % 2 else 1.5))
		_next = randf_range(0.09, 0.22) / maxf(_force, 0.25)
	if _force < 0.02:
		_force = 0.0
		set_process(false)
