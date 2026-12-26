extends "res://game/props/bowling/bar_phone.gd"
## The telephone at the end of the bar. BRyant 4-0147 is this one.

var _on_line: Voice


func _init() -> void:
	own = "2740147"
	paint = "#0e0d10 r0.2"
	answers = ["phone_2", "phone_1", "phone_3"]
	dial_at = Vector3(0, 0.0625, 0.0655)
	slope = PI / 4.0


func _make_phone() -> void:
	_receiver = pivot(Vector3(0, 0.122, -0.011))
	part(LullShapes.mesh("PhoneHandset"), Vector3.ZERO, _receiver)


func _say(line: String) -> void:
	if line.begins_with("phone_"):
		if _on_line == null:
			_on_line = Voice.add_to(self, Vector3(0, 0.2, 0.1), -4.0)
		_on_line.speak("jazz_bar/" + line)
	else:
		super(line)


func _hang_up() -> void:
	if _on_line != null and _on_line.is_speaking():
		_on_line.quiet()
	super()
