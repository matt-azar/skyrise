extends Prop
## A half-full cup, still warm.

var _tea: MeshInstance3D
var _sips := 0


func _ready() -> void:
	_tea = cylinder(0.031, 0.002, Vector3(0, 0.043, 0), "#4a2410 r0.12")
	handle("Take a sip", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		if _sips >= 3:
			Captions.say(self, "Only tea leaves are left.")
			return
		_sips += 1
		sound("penthouse_sip", Vector3(0, 0.1, 0), -8.0)
		_tea.position.y -= 0.009
		_tea.scale = Vector3(1.0 - _sips * 0.09, 1, 1.0 - _sips * 0.09)
		_tea.visible = _sips < 3
		Captions.say(self, ["The tea is still warm.", "There is honey in it.", "The cup is empty."][_sips - 1]))
