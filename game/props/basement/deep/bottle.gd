class_name DeepBottle
extends Prop
## A corked bottle bobbing in the canal, with a note in it. It can be fished out from
## the bank, from the boat or by wading. The words are in data/documents/basement_deep.json.
## The origin is on the water's surface.

@export var note := "bottle_1"

var taken := false
var _glass: Node3D
var _handle: Interactable
var _time := 0.0


func _ready() -> void:
	remember()
	_glass = pivot(Vector3.ZERO)
	var body := lathe([Vector2(0, -0.13), Vector2(0.038, -0.13), Vector2(0.04, 0.02), Vector2(0.015, 0.09), Vector2(0.015, 0.14), Vector2(0, 0.14)] as Array[Vector2], Vector3.ZERO, "#3b6a52 r0.08 a0.6", _glass)
	body.name = "Glass"
	cylinder(0.014, 0.03, Vector3(0, 0.15, 0), "#8a6a44 r0.9", _glass)
	cylinder(0.017, 0.12, Vector3(0, -0.04, 0), "#e6dcc0 r0.9", _glass)
	_glass.rotation.x = 1.15
	_handle = handle("Fish out the bottle", Vector3(0.5, 0.5, 0.5), Vector3(0, 0.05, 0), _on_used)
	_time = position.x


func _on_used(_player: Player) -> void:
	if taken:
		return
	taken = true
	_show()
	sound("deep_cork", Vector3.ZERO, -6.0)
	var waters := DeepWaters.of(self)
	waters.note("bottle:" + note)
	waters.ripple(Vector2(global_position.x, global_position.z), 1.2)
	fact(note)
	var text := ""
	for block: Dictionary in Document.find("basement_deep/" + note).pages[0]:
		if block.has("hand"):
			text = block.hand
	Captions.say(self, "\"%s\"" % text, 3.0 + text.length() * 0.07)


func _show() -> void:
	_glass.visible = not taken
	_handle.enabled = not taken


func _process(delta: float) -> void:
	if taken:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_squared_to(global_position) > 500.0:
		return
	_time += delta
	_glass.position.y = sin(_time * 1.3) * 0.015
	_glass.rotation = Vector3(1.15 + sin(_time * 0.9) * 0.12, _time * 0.07, sin(_time * 1.1) * 0.1)


func capture() -> Dictionary:
	return {"taken": taken}


func restore(state: Dictionary) -> void:
	taken = state.taken
	_show()
