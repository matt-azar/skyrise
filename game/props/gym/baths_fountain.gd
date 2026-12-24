extends Prop
## A drinking fountain. The water comes up a little before you are ready.

var _arc: MeshInstance3D
var _noise: AudioStreamPlayer3D
var _sips := 0


func _ready() -> void:
	var path: Array[Vector3] = []
	for i: int in 9:
		var along := i / 8.0
		path.append(Vector3(0.12 - 0.2 * along, 0.99 + 0.36 * along * (1.0 - along) * 1.5 - 0.06 * along, 0.12))
	_arc = tube(path, 0.007, "#d8ecf4 r0.05 a0.6")
	_arc.hide()
	_noise = loop("loop_water_tap", Vector3(0, 0.95, 0.1), -16.0, 8.0)
	handle("Drink", Vector3(0.44, 0.34, 0.4), Vector3(0, 0.98, 0.08), func(_player: Player) -> void:
		if _arc.visible:
			return
		_arc.show()
		_noise.play()
		await get_tree().create_timer(0.8, false).timeout
		sound("slurp", Vector3(0, 1.1, 0.2), -14.0, 1.2)
		var lines: Array = GymBaths.data().says.fountain
		Captions.say(self, lines[_sips % lines.size()])
		_sips += 1
		await get_tree().create_timer(1.4, false).timeout
		_arc.hide()
		_noise.stop())
