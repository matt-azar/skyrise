extends BarNeon
## "The Lounge" with a glass beside it, whose olive blinks.

var _olive: ShaderMaterial
var _blink: Timer
var _bright := true


func _ready() -> void:
	_build_sign("lounge", Vector2(2.4, 0.8), -1)
	_olive = _tubes[1]
	lights.append(lamp(Vector3(0, 0.3, 0.7), Color("ff8a4c"), 0.9, 3.6))
	_power(Vector3(0, 0.4, 0.1), 5.0)
	_blink = Timer.new()
	_blink.wait_time = 0.9
	_blink.autostart = true
	_blink.timeout.connect(func() -> void:
		_bright = not _bright
		if on:
			_olive.set_shader_parameter(&"power", 1.0 if _bright else 0.12))
	add_child(_blink)
	handle("Switch the sign", Vector3(2.35, 0.75, 0.1), Vector3(0, 0.4, 0.08), _on_used)
	set_up()
