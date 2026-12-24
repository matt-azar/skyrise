extends Prop
## A folded bar rag, and the ring some wet glass left beside it. Wiping takes the ring away for the evening.

const FROM := Vector3(0.13, 0.0, 0.05)

var clean := false

var _cloth: Node3D
var _mark: MeshInstance3D
var _sheen: MeshInstance3D
var _busy := false


func _ready() -> void:
	_cloth = pivot(FROM)
	for i: int in 3:
		rounded(Vector3(0.15 - i * 0.004, 0.0075, 0.1), 0.0035, Vector3(0.002 * i, 0.005 + i * 0.0072, -0.001 * i), "#ddd5c4 r0.95", _cloth)
		box(Vector3(0.008, 0.0077, 0.1005), Vector3(0.05, 0.005 + i * 0.0072, -0.001 * i), "#8a2a26 r0.95", _cloth)
	_mark = part(Shapes.lathe(PackedVector2Array([Vector2(0.037, 0.0006), Vector2(0.0345, 0.0014), Vector2(0.032, 0.0006)]), Blocks.material("#c8b8a8 r0.05 a0.35"), 32), Vector3(-0.1, 0.0004, -0.02))
	_sheen = part(Shapes.lathe(PackedVector2Array([Vector2(0.2, 0.0004), Vector2(0.15, 0.0009), Vector2(0, 0.0009)]), Blocks.material("#8a9094 r0.02 a0.18"), 28), Vector3(-0.06, 0.0002, 0.0))
	_sheen.scale.z = 0.6
	_sheen.hide()
	handle("Wipe the bar", Vector3(0.2, 0.05, 0.15), FROM + Vector3(0, 0.02, 0), func(_player: Player) -> void: _wipe())


func _wipe() -> void:
	if _busy:
		return
	_busy = true
	sound("bowling_bar_wipe", Vector3.ZERO, -8.0)
	_sheen.show()
	_sheen.transparency = 1.0
	var tween := create_tween()
	tween.tween_method(func(time: float) -> void:
		var spread := sin(minf(time / 1.8, 1.0) * PI)
		_cloth.position = FROM.lerp(Vector3(-0.06, 0, 0), spread) + Vector3(cos(time * 9.0) * 0.1, 0, sin(time * 9.0) * 0.05) * spread
		_cloth.rotation.y = sin(time * 9.0) * 0.25 * spread
		_sheen.transparency = 1.0 - spread * 0.8 if time < 0.9 else 0.2
		if time > 0.9:
			_mark.hide(), 0.0, 1.8, 1.8)
	tween.tween_callback(func() -> void:
		clean = true
		_busy = false
		_cloth.transform = Transform3D(Basis.IDENTITY, FROM))
	tween.tween_property(_sheen, "transparency", 1.0, 7.0)
	tween.tween_callback(_sheen.hide)
