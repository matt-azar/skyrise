extends Prop
## A basin, a jug and a towel. `basin` is the middle of the basin's foot.

@export var basin := [0.0, 0.78, 0.0]

var _at := Vector3.ZERO
var _jug: MeshInstance3D
var _washed := 0
var _busy := false


func _ready() -> void:
	_at = Vector3(basin[0], basin[1], basin[2])
	_jug = part(HotelParts.shared("moby_inn_jug", func() -> Array:
		const GLAZE := "#b9b5a4 r0.35"
		return [HotelParts.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.075, 0.05), Vector2(0.07, 0.12), Vector2(0.042, 0.18), Vector2(0.05, 0.215), Vector2(0.045, 0.213), Vector2(0.036, 0.18), Vector2(0, 0.16)] as Array[Vector2], 0, 0, 0, GLAZE), HotelParts.tube([Vector3(-0.045, 0.20, 0), Vector3(-0.10, 0.19, 0), Vector3(-0.11, 0.12, 0), Vector3(-0.07, 0.07, 0)] as Array[Vector3], 0.008, GLAZE), HotelParts.lathe([Vector2(0.0725, 0), Vector2(0.0755, 0.004), Vector2(0.0725, 0.008)] as Array[Vector2], 0, 0.095, 0, "#35516f r0.4")]), _home())
	handle("Wash your face", Vector3(0.42, 0.24, 0.40), _at + Vector3(0, 0.12, 0), _on_washed)


func _home() -> Vector3:
	return _at + Vector3(0.215, 0, -0.10)


func _on_washed(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var over := _at + Vector3(0.20, 0.24, -0.02)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_jug, "position", over, 0.4)
	tween.tween_property(_jug, "rotation:z", 1.25, 0.4)
	tween.tween_callback(sound.bind("moby_inn_splash", _at, -7.0))
	tween.tween_interval(1.0)
	tween.tween_property(_jug, "rotation:z", 0.0, 0.3)
	tween.tween_property(_jug, "position", _home(), 0.4)
	tween.tween_callback(func() -> void:
		_busy = false
		_washed += 1
		Captions.say(self, "There is ice in it. You are awake now." if _washed % 2 == 1 else "“Restricting his ablutions to his chest, arms, and hands.” It is that cold. He was right."))
