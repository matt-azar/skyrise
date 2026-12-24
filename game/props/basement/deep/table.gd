class_name DeepTable
extends Prop
## The finds table: a felt with six labeled places. The origin is on the table top.

var laid: Array = []
var _places: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	remember()
	box(Vector3(1.7, 0.006, 0.62), Vector3(0, 0.003, 0), "#23332c r0.98")
	var i := 0
	for id: String in DeepFinds.ALL:
		var at := Vector3(-0.68 + i * 0.27, 0.008, -0.08)
		var spot := pivot(at)
		DeepFinds.build(self, id, spot)
		_places[id] = spot
		var card := box(Vector3(0.21, 0.002, 0.13), at + Vector3(0, 0, 0.2), "#e6dcc0 r0.9")
		card.name = "Card%d" % i
		var text := words(DeepFinds.ALL[id].label, 0.02, at + Vector3(0, 0.0025, 0.2), Color("2a2622"), "hand")
		text.rotation.x = -PI / 2.0
		text.visibility_range_end = 5.0
		_handles[id] = handle("", Vector3(0.25, 0.14, 0.5), at + Vector3(0, 0.06, 0.08), _on_used.bind(id))
		i += 1
	Blocks.light_from_probes(self)
	_show()


func _on_used(player: Player, id: String) -> void:
	var carried := Hands.carried(self)
	if carried != null and carried.data.has("find"):
		var found: String = carried.data.find
		Hands.of(player).discard()
		laid.append(found)
		DeepWaters.of(self).note("laid:" + found)
		sound("deep_tap", _places[found].position, -10.0)
		if laid.size() == DeepFinds.ALL.size():
			fact("deep_all_finds")
			Captions.say(self, "All six. In order, the oldest is the button.", 4.5)
		_show()
	elif laid.has(id):
		Captions.say(self, DeepFinds.ALL[id].soil)
	else:
		Captions.say(self, "The label is written. The thing isn't here yet.")


func _show() -> void:
	for id: String in _places:
		_places[id].visible = laid.has(id)
		_handles[id].prompt = ("Look at the " + String(DeepFinds.ALL[id].name)) if laid.has(id) else "Lay a find on its label"


func capture() -> Dictionary:
	return {"laid": laid.duplicate()}


func restore(state: Dictionary) -> void:
	laid = (state.laid as Array).duplicate()
	_show()
