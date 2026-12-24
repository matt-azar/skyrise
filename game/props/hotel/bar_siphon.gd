extends Prop
## A soda siphon with a mind to spray.

var _spray: Node3D
var _hiss: AudioStreamPlayer3D
var _busy := false


func _ready() -> void:
	_spray = pivot(Vector3(0, 0.23, 0.085))
	for i: int in 7:
		var drops: Array[Vector3] = []
		for j: int in 6:
			var along := j * 0.055
			drops.append(Vector3(sin(i * 0.9) * along * 0.14, cos(i * 1.7) * along * 0.12 + along * 0.25 - along * along * 1.9, along))
		tube(drops, 0.0022, "#e6f4f6 r0.1 a0.6", _spray)
	_spray.hide()
	_hiss = loop("loop_soda", Vector3(0, 0.23, 0.1), -8.0, 12.0)
	handle("Squirt the siphon", Vector3(0.14, 0.32, 0.18), Vector3(0, 0.16, 0.02), _on_used)


func _on_used(player: Player) -> void:
	if _busy:
		return
	_busy = true
	_spray.show()
	_hiss.play()
	if Hands.has(self, "drink"):
		Captions.say(player, "It was fine as it was. Now it is fizzy.")
	await get_tree().create_timer(0.7, false).timeout
	_spray.hide()
	_hiss.stop()
	_busy = false
