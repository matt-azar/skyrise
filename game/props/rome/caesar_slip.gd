class_name RomeCaesarSlip
extends Prop
## A slip of papyrus in cipher, hidden somewhere in the house. It is read on the desk in the study.

@export var number := 1
## Lead, for the one in the water.
@export var lead := false

const SAID: Array[String] = ["", "It was under the mat, where anyone would look.", "It was behind the gods. They saw nothing.", "It was on the couch, by Ligarius. There is gravy on it.", "It was in the pool, scratched on lead, for the damp."]

var _mesh: Node3D
var _handle: Interactable


func _ready() -> void:
	_mesh = pivot(Vector3.ZERO)
	if lead:
		rounded(Vector3(0.17, 0.008, 0.11), 0.003, Vector3(0, 0.004, 0), "#7d8288 r0.5 m0.6", _mesh)
		for i: int in 3:
			box(Vector3(0.12, 0.001, 0.006), Vector3(0, 0.0085, -0.03 + i * 0.03), "#c9ced2 r0.5", _mesh)
	else:
		rounded(Vector3(0.2, 0.004, 0.07), 0.001, Vector3(0, 0.003, 0), "#e2d3ab r0.9", _mesh)
		words(RomeCaesarCipher.shifted("KEEP", number * 5), 0.03, Vector3(0, 0.0056, 0), Color("2a211b"), "typed", _mesh).rotation.x = -PI / 2.0
	_handle = handle("Take the scratched sheet of lead" if lead else "Take the slip of paper", Vector3(0.26, 0.12, 0.2), Vector3(0, 0.03, 0), func(_player: Player) -> void: take())
	var rome := Rome.of(self)
	if rome != null:
		rome.restored.connect(_show)
	_show()


func take() -> void:
	var kept := RomeCaesarHouse.memory(self)
	(kept.get_or_add("slips", {}) as Dictionary)[str(number)] = true
	sound("page", Vector3.ZERO, -6.0)
	Captions.say(self, SAID[number] + " It goes on the desk in the study.", 4.6)
	_show()


func _show() -> void:
	var gone := (RomeCaesarHouse.memory(self).get("slips", {}) as Dictionary).has(str(number))
	_mesh.visible = not gone
	_handle.enabled = not gone
