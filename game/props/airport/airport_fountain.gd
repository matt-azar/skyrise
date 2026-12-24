class_name AirportFountain
extends Prop
## A pair of steel drinking fountains, one lower than the other. The low one runs a
## moment longer than it should.

var _arcs: Array[ShaderMaterial] = []
var _flow: Array[float] = [0.0, 0.0]
var _left: Array[float] = [0.0, 0.0]
var _run: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	for i: int in 2:
		var at := Vector3(-0.27 + i * 0.54, 0.98 - i * 0.16, 0.24)
		var path := PackedVector3Array()
		for step: int in 15:
			var t := step / 14.0
			path.append(at + Vector3(0.10 - t * 0.2, 0.03 + 0.42 * t - 0.48 * t * t, 0))
		var water := ShaderMaterial.new()
		water.shader = load("res://game/props/airport/water.gdshader") as Shader
		var tool := AirportKit.sweep(_circle(0.006), path, water, true)
		part(tool, Vector3.ZERO).visibility_range_end = 12.0
		_arcs.append(water)
		_run.append(loop("loop_airport_water", at, -12.0, 8.0))
		handle("Drink", Vector3(0.44, 0.24, 0.42), at + Vector3(0, 0.05, 0), _drink.bind(i))
	set_process(false)


func _circle(radius: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in 7:
		ring.append(Vector2(cos(-TAU * i / 7.0), sin(-TAU * i / 7.0)) * radius)
	return ring


func _drink(_player: Player, which: int) -> void:
	_left[which] = 2.6 if which == 0 else 4.2
	if not _run[which].playing:
		_run[which].play(randf())
	set_process(true)
	Captions.say(self, "Cold, with a taste of pennies." if which == 0 else "This one is colder. It is the colder of the two.")


func _process(delta: float) -> void:
	var busy := false
	for i: int in 2:
		_left[i] -= delta
		_flow[i] = move_toward(_flow[i], 1.0 if _left[i] > 0.0 else 0.0, delta * 5.0)
		_arcs[i].set_shader_parameter(&"flow", _flow[i] * 0.42)
		if _left[i] > 0.0 or _flow[i] > 0.0:
			busy = true
		elif _run[i].playing:
			_run[i].stop()
	if not busy:
		set_process(false)
