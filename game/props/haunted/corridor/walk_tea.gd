class_name HauntedWalkTea
extends Prop
## A place laid on the long walk, with hot tea.

var _tea: MeshInstance3D


func _ready() -> void:
	_tea = cylinder(0.034, 0.002, Vector3(-0.05, 0.772, 0.06), "#5a2c10 r0.1")
	var card := words("Tea\nPlease leave\nthe cup", 0.017, Vector3(0.09, 0.775, 0.0865), Color("#2a2018"), "hand")
	card.rotation.x = -0.35
	card.line_spacing = -8.0
	handle("Drink the tea", Vector3(0.14, 0.12, 0.14), Vector3(-0.05, 0.78, 0.06), _on_used)
	visibility_changed.connect(_lay)


func _lay() -> void:
	if not is_visible_in_tree():
		return
	_tea.visible = true


func _on_used(_player: Player) -> void:
	if not _tea.visible:
		Captions.say(self, "The cup is empty.")
		return
	_tea.visible = false
	sound("greenhouse_sip", Vector3(0, 0.8, 0), -6.0)
	Captions.say(self, "The tea is hot.")
