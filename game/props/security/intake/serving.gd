extends Prop
## "Now serving". It hangs from the ceiling and counts up to the visitor.

var _digits: Array[Label3D] = []
var _voice: Voice


func _ready() -> void:
	for turn: float in [0.0, PI]:
		var side := pivot(Vector3.ZERO)
		side.rotation.y = turn
		words("NOW SERVING", 0.1, Vector3(-0.24, 0.0, 0.065), Color("dfe6dc"), "sign", side).double_sided = false
		var digits := words("", 0.27, Vector3(0.38, 0.0, 0.066), Color(1.5, 0.95, 0.35), "terminal", side)
		digits.double_sided = false
		_digits.append(digits)
	_voice = Voice.add_to(self, Vector3.ZERO, -4.0)
	_voice.earshot = 12.0
	var intake := SecurityIntake.of(self)
	if intake == null: # The board may come after this sign.
		await get_tree().process_frame
		intake = SecurityIntake.of(self)
	intake.changed.connect(_show.bind(intake))
	intake.called.connect(_on_called.bind(intake))
	_show(intake)


func _show(intake: SecurityIntake) -> void:
	for digits: Label3D in _digits:
		digits.text = "%03d" % intake.serving


func _on_called(number: int, intake: SecurityIntake) -> void:
	sound("security_intake_chime", Vector3.ZERO, -8.0)
	if number == intake.number:
		_voice.speak("security_intake/next" if intake.visits < 2 else "security_intake/again")
