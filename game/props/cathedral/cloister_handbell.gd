extends Prop
## The bell that calls the chapter to order.

const LINES: Array[String] = ["Order. Thirty-nine empty seats come to it at once.", "The note goes round the room, seat by seat, and comes back to you.", "Nobody objects."]

var _bell: Node3D
var _rung := 0
var _busy := false


func _ready() -> void:
	_bell = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.05, 0), Vector2(0.056, 0.004), Vector2(0.048, 0.02), Vector2(0.036, 0.06), Vector2(0.026, 0.078), Vector2(0, 0.082)], Vector3.ZERO, CathedralCloister.BRASS)
	made.lathe([Vector2(0.006, 0), Vector2(0.01, 0.02), Vector2(0.007, 0.04), Vector2(0.014, 0.075), Vector2(0.009, 0.095), Vector2(0, 0.1)], Vector3(0, 0.08, 0), "#33231a r0.4")
	part(made.build(), Vector3.ZERO, _bell)
	handle("Call the chapter to order", Vector3(0.16, 0.24, 0.16), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		var swing := create_tween()
		swing.tween_property(_bell, ^"position:y", 0.16, 0.2)
		for i: int in 3:
			swing.tween_property(_bell, ^"rotation:z", 0.7 if i % 2 else -0.7, 0.12)
			swing.tween_callback(sound.bind("cathedral_cloister_handbell", Vector3(0, 0.15, 0), -6.0 - i * 2.0))
		swing.tween_property(_bell, ^"rotation:z", 0.0, 0.15)
		swing.tween_property(_bell, ^"position:y", 0.0, 0.25)
		await swing.finished
		Captions.say(self, LINES[_rung % LINES.size()])
		_rung += 1
		_busy = false)
