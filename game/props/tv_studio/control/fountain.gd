extends Prop
## A drinking fountain. Hold something under it and it fills that instead.

const SPOUT := Vector3(0.13, 0.955, 0.2)

var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _left := 0.0
var _drinks := 0


func _ready() -> void:
	tube([SPOUT + Vector3(0.0, -0.06, 0), SPOUT, SPOUT + Vector3(-0.012, 0.012, 0)], 0.009, "chrome")
	rounded(Vector3(0.05, 0.05, 0.012), 0.005, Vector3(0.15, 0.83, 0.365), "chrome")
	var arc: Array[Vector3] = []
	for i: int in 9:
		var t := i / 8.0
		arc.append(SPOUT + Vector3(-0.015 - 0.22 * t, 0.012 + 0.3 * t - 0.36 * t * t, 0))
	_stream = tube(arc, 0.0055, "#d8ecf4 r0.05 a0.55")
	_stream.hide()
	_hiss = loop("loop_water_tap", SPOUT, -16.0, 9.0)
	handle("Drink", Vector3(0.46, 0.3, 0.42), Vector3(0, 0.92, 0.2), func(_player: Player) -> void:
		_left = 2.2
		_stream.show()
		if not _hiss.playing:
			_hiss.play()
		var held := Hands.carried(self)
		if held != null and held.data.has("water"):
			held.data["water"] = 1.0
			held.data["filled"] = true
			Captions.say(self, "Filled to the top.")
			return
		sound("slurp", SPOUT, -14.0, 1.2)
		Captions.say(self, ["Cold.", "Very cold. It tastes a little of pennies.", "You were thirstier than you thought."][mini(_drinks, 2)])
		_drinks += 1)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_stream.hide()
			_hiss.stop()
