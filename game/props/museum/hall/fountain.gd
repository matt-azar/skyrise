extends Prop
## A marble drinking fountain. It also fills anything that holds water.

var _stream: Node3D
var _hiss: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	_stream = pivot(Vector3.ZERO)
	var arc: Array[Vector3] = []
	for i: int in 11:
		var along := i / 10.0
		arc.append(Vector3(0.11 - along * 0.2, 0.965 + 0.09 * (1.0 - pow(along * 2.0 - 1.0, 2.0)) - along * 0.05, 0.2))
	tube(arc, 0.0055, "#d8ecf4 r0.05 a0.5", _stream)
	_stream.hide()
	_hiss = loop("loop_water_tap", Vector3(0, 0.95, 0.2), -20.0, 9.0)
	handle("Drink", Vector3(0.46, 0.3, 0.4), Vector3(0, 0.98, 0.2), _drink)
	set_process(false)


func _drink(player: Player) -> void:
	_left = 2.2
	_stream.show()
	_hiss.play()
	set_process(true)
	var held := Hands.carried(self)
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled to the top.")
	else:
		sound("slurp", Vector3(0, 0.98, 0.2), -20.0, 0.9)
		Captions.say(self, "Very cold. It tastes faintly of stone.")


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_stream.hide()
		_hiss.stop()
		set_process(false)
