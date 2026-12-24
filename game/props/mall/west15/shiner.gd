extends Prop
## An electric shoe shiner with a red brush and a black one.

const SECONDS := 5.0

var _brushes: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _left := 0.0
var _speed := 0.0
var _shines := 0


func _ready() -> void:
	for i: int in 2:
		var brush := pivot(Vector3((i - 0.5) * 0.3, 0.22, 0.16))
		brush.rotation.z = PI / 2.0
		var tint: String = ["#a02030 r1", "#1d1f24 r1"][i]
		lathe([Vector2(0, -0.09), Vector2(0.075, -0.085), Vector2(0.095, -0.05), Vector2(0.1, 0), Vector2(0.095, 0.05), Vector2(0.075, 0.085), Vector2(0, 0.09)], Vector3.ZERO, tint, brush)
		for j: int in 7: # Tufts, so that turning shows.
			var a := j * TAU / 7.0
			box(Vector3(0.018, 0.13, 0.018), Vector3(cos(a) * 0.095, 0, sin(a) * 0.095), ["#d05060 r1", "#4a4c54 r1"][i], brush)
		_brushes.append(brush)
	_hum = loop("loop_mall_w15_brushes", Vector3(0, 0.3, 0.1), -12.0)
	handle("Shine your shoes", Vector3(0.7, 0.5, 0.3), Vector3(0, 0.85, 0.1), func(_player: Player) -> void:
		if _left <= 0.0:
			sound("button", Vector3(0, 1.0, 0.1), -8.0, 0.8)
			_hum.play()
			Captions.say(self, ["Brown on the left, black on the right. You are now the cleanest thing on this level.", "They were clean. Now they are smug.", "There is not much shoe left."][mini(_shines, 2)])
			_shines += 1
		_left = SECONDS
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	_speed = move_toward(_speed, 22.0 if _left > 0.0 else 0.0, delta * 26.0)
	_hum.pitch_scale = maxf(_speed / 22.0, 0.3)
	for i: int in 2:
		_brushes[i].rotate_object_local(Vector3.UP, _speed * delta * (1.0 if i == 0 else -1.0))
	if _speed <= 0.0 and _left <= 0.0:
		_hum.stop()
		set_process(false)
