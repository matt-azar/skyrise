class_name HauntedWalkTea
extends Prop
## A place laid for whoever is walking, with the tea poured a moment ago.

var _tea: MeshInstance3D
var _card: Label3D


func _ready() -> void:
	_tea = cylinder(0.034, 0.002, Vector3(-0.05, 0.772, 0.06), "#5a2c10 r0.1")
	_card = words("", 0.017, Vector3(0.09, 0.775, 0.0865), Color("#2a2018"), "hand")
	_card.rotation.x = -0.35
	_card.line_spacing = -8.0
	handle("Drink the tea", Vector3(0.14, 0.12, 0.14), Vector3(-0.05, 0.78, 0.06), _on_used)
	visibility_changed.connect(_lay)


func _lay() -> void:
	if not is_visible_in_tree():
		return
	_tea.visible = true
	var now := Time.get_time_dict_from_system()
	var hour := int(now.hour) % 12
	var held := Hands.carried(self)
	_card.text = "Tea for one\n%d:%02d %s\n%s" % [12 if hour == 0 else hour, now.minute, "AM" if now.hour < 12 else "PM",
			"Your %s\nmay stay" % held.title.to_lower() if held != null else "No need\nto dress"]


func _on_used(_player: Player) -> void:
	if not _tea.visible:
		Captions.say(self, "You have had your tea.")
		return
	_tea.visible = false
	sound("greenhouse_sip", Vector3(0, 0.8, 0), -6.0)
	Captions.say(self, "Still hot. It was poured for exactly when you would get here.")
