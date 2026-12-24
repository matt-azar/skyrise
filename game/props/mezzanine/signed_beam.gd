extends Prop
## The last beam, with chalk names on it. There is a stick of chalk, and room.

const NAMES: Array[Array] = [
	["T. Rourke", -1.35, 0.045, 0.06], ["Big Sal", -0.95, -0.06, -0.05], ["LOCAL 40", -0.45, 0.05, 0.02], ["Ferris + Dee", -0.35, -0.075, 0.04],
	["J. Okafor 11/67", 0.2, 0.04, -0.03], ["Hale", 0.55, -0.07, 0.08], ["84!", 0.8, 0.05, -0.1], ["we were here", 1.25, -0.06, 0.03],
]

var signed := 0

var _marks: Array[Label3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for entry: Array in NAMES:
		_chalk(entry[0], Vector3(entry[1], 0.825 + entry[2], 0.012), entry[3])
	for i: int in 3:
		var mark := _chalk(["me", "me too", "still here"][i], Vector3([1.42, -0.72, 0.02][i], [0.9, 0.9, 0.755][i], 0.012), [0.1, -0.06, 0.05][i])
		mark.hide()
		_marks.append(mark)
	for i: int in 3:
		cylinder(0.006, 0.07, Vector3(1.5 - i * 0.03, 1.037, 0.08 - i * 0.02), "#efece2 r0.95").rotation = Vector3(PI / 2.0, 0.6 + i, 0)
	_handle = handle("Sign the beam", Vector3(3.3, 0.42, 0.1), Vector3(0, 0.83, 0.1), func(_player: Player) -> void:
		if signed >= _marks.size():
			return
		signed += 1
		sound("page", Vector3(1.0, 0.9, 0), -8.0, 1.7)
		_show()
		if signed == _marks.size():
			Captions.say(self, "That last one is not your handwriting."))
	_show()


func capture() -> Variant:
	return signed


func restore(state: Variant) -> void:
	signed = int(state)
	_show()


func _show() -> void:
	for i: int in _marks.size():
		_marks[i].visible = i < signed
	_handle.enabled = signed < _marks.size()


func _chalk(text: String, at: Vector3, tilt: float) -> Label3D:
	var label := words(text, 0.1, at, Color("e9e4d4d8"), "hand")
	label.rotation.z = tilt
	label.visibility_range_end = 12.0
	return label
