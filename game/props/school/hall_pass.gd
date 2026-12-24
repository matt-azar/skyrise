extends Prop
## The one pass for Room 12, on its hook.

var _hung: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	tube([Vector3(0, 0, 0), Vector3(0, 0, 0.03), Vector3(0, 0.015, 0.035)], 0.003, SchoolKit.CHROME)
	_hung = part(SchoolThings.mesh("pass"), Vector3(0, -0.24, 0.02))
	_handle = handle("Take the hall pass", Vector3(0.18, 0.32, 0.06), Vector3(0, -0.12, 0.03), func(player: Player) -> void:
		if Hands.has(self, "school_pass"):
			Hands.of(player).discard()
		else:
			var made := SchoolThings.held("pass", "Hall pass", "A hall pass for Room 12.")
			made.pose.origin.x = 0.24
			Hands.of(player).take(made)
			fact("school_pass")
		sound("click", Vector3.ZERO, -10.0, 0.6))


func _process(_delta: float) -> void:
	var out := Hands.has(self, "school_pass")
	_hung.visible = not out
	_handle.prompt = "Hang up the hall pass" if out else "Take the hall pass"
