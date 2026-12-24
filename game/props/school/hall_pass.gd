extends Prop
## The one pass for Room 12, on its hook. Take it out for a while, and the
## office has something to say.

const PATIENCE := 40.0

var _hung: MeshInstance3D
var _handle: Interactable
var _out := 0.0
var _called := false


func _ready() -> void:
	tube([Vector3(0, 0, 0), Vector3(0, 0, 0.03), Vector3(0, 0.015, 0.035)], 0.003, SchoolKit.CHROME)
	_hung = part(SchoolThings.mesh("pass"), Vector3(0, -0.24, 0.02))
	_handle = handle("Take the hall pass", Vector3(0.18, 0.32, 0.06), Vector3(0, -0.12, 0.03), func(player: Player) -> void:
		if Hands.has(self, "school_pass"):
			Hands.of(player).discard()
			_out = 0.0
			Captions.say(self, "Back before anyone noticed.")
		else:
			var made := SchoolThings.held("pass", "Hall pass", "Room 12. One at a time.")
			made.pose.origin.x = 0.24
			Hands.of(player).take(made)
		sound("click", Vector3.ZERO, -10.0, 0.6))


func _process(delta: float) -> void:
	var out := Hands.has(self, "school_pass")
	_hung.visible = not out
	_handle.prompt = "Hang up the hall pass" if out else "Take the hall pass"
	if not out or _called:
		return
	_out += delta
	if _out > PATIENCE:
		_called = true
		var school := School.of(self)
		if school != null:
			school.memory["pass"] = true
			school.announce("pass_back")
			fact("school_pass")
