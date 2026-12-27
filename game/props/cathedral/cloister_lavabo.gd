extends Prop
## The hand basin. Water runs from the dolphin's mouth into the bowl.

const MOUTH := Vector3(0, 1.145, 0.30)
const BOWL := Vector3(0, 0.945, 0.24)

var _stream: MeshInstance3D
var _pool: MeshInstance3D
var _busy := false


func _ready() -> void:
	_stream = cylinder(0.005, 1.0, Vector3.ZERO, "#cfe0e4 r0.05")
	_stream.hide()
	_pool = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0)]), Blocks.material("#4a5a58 r0.04"), 28), BOWL)
	_pool.scale = Vector3(1, 1, 0.72)
	_pool.hide()
	handle("Wash your hands", Vector3(0.5, 0.7, 0.42), Vector3(0, 1.2, 0.24), _wash)


func _wash(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	Captions.say(self, "The water is cold.")
	sound("greenhouse_pour", MOUTH, -10.0, 1.2)
	_stream.show()
	_pool.show()
	var run := create_tween()
	run.tween_method(func(t: float) -> void:
		var low := lerpf(MOUTH.y, BOWL.y, minf(t * 6.0, 1.0))
		var high := lerpf(MOUTH.y, BOWL.y, clampf(t * 6.0 - 5.0, 0.0, 1.0))
		_stream.scale.y = maxf(high - low, 0.001)
		_stream.position = Vector3(MOUTH.x, (low + high) / 2.0, MOUTH.z)
		_pool.position.y = BOWL.y - 0.035 + 0.035 * sin(t * PI), 0.0, 1.0, 3.2)
	await run.finished
	_stream.hide()
	_pool.hide()
	_busy = false
