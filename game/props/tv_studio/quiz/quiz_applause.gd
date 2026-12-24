extends Prop
## The sign that tells the audience what to do, and the tape that does it for
## them.

const SECONDS: Dictionary[String, float] = {"applause": 5.8, "laugh": 3.2, "ooh": 2.0, "aww": 2.0}

var _words: Label3D
var _glass: MeshInstance3D
var _left := 0.0
var _wait := 0.0


func _ready() -> void:
	QuizSet.join(self, &"quiz_applause")
	_glass = rounded(Vector3(1.62, 0.44, 0.03), 0.01, Vector3(0, 0.28, 0.075), "#ff3a24 g3")
	_words = words("APPLAUSE", 0.33, Vector3(0, 0.275, 0.1), Color.WHITE, "bold")
	_show(false)
	set_process(false)


func is_lit() -> bool:
	return _left > 0.0


## Runs a piece of tape: "applause", "laugh", "ooh" or "aww".
func quiz_crowd(kind: String) -> void:
	if _wait > 0.0: # One crowd at a time.
		return
	_wait = 0.6
	sound("tv_quiz_" + kind, Vector3(0, -0.6, 3.0), -5.0 if kind == "applause" else -3.0, randf_range(0.98, 1.02))
	if kind == "applause":
		_left = SECONDS[kind]
	set_process(true)


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	_left = maxf(_left - delta, 0.0)
	_show(_left > 0.0 and fmod(_left, 0.7) > 0.18)
	if _left <= 0.0 and _wait <= 0.0:
		set_process(false)


func _show(lit: bool) -> void:
	_glass.visible = lit
	_words.modulate = Color(1, 0.96, 0.9) * 1.3 if lit else Color("#6a3026")
