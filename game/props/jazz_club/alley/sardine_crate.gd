extends Prop
## A case of sardines for somebody's back bar, with the lid already off.

var left := 6

var _tins: Array[Node3D] = []
var _take: Interactable


func _ready() -> void:
	remember()
	for i: int in 6:
		var tin := pivot(Vector3(-0.09 + (i % 2) * 0.2, 0.64 + (i / 2) * 0.0, -0.1 + (i / 2) * 0.11))
		add_tin(tin)
		_tins.append(tin)
	words("PILOT'S WIFE\nSARDINES", 0.05, Vector3(0.05, 0.49, 0.2), Color("2a1c12"), "sign")
	_take = handle("Take a tin of sardines", Vector3(0.46, 0.14, 0.36), Vector3(0.05, 0.66, 0.01), _on_take)
	_show()


static func add_tin(parent: Node3D) -> void:
	Blocks.add_mesh(parent, "Tin", Blocks.rounded_mesh(Vector3(0.11, 0.026, 0.075), 0.01, "#c9a24a r0.3 m0.8"), Vector3(0, 0.013, 0))
	Blocks.add_mesh(parent, "Label", Blocks.box_mesh(Vector3(0.085, 0.001, 0.052), "#a5342a r0.5"), Vector3(0, 0.0267, 0))
	Blocks.add_mesh(parent, "Fish", Blocks.rounded_mesh(Vector3(0.05, 0.002, 0.012), 0.001, "#e8dcb8 r0.5"), Vector3(0, 0.0275, 0))
	Blocks.add_mesh(parent, "Key", Blocks.box_mesh(Vector3(0.004, 0.003, 0.05), "#c9c8c4 r0.25 m1"), Vector3(0.048, 0.028, 0))


func _show() -> void:
	for i: int in _tins.size():
		_tins[i].visible = i < left
	LullAlley.allow(_take, left > 0)


func _on_take(player: Player) -> void:
	left -= 1
	_show()
	var tin := Held.new(&"jazz_sardines", "Tin of sardines", Vector3(0.11, 0.03, 0.08))
	add_tin(tin)
	tin.verb = "Read the label"
	tin.on_use = func(by: Player) -> void: Captions.say(by, "\"Pilot's Wife Sardines. He is always away, so she eats well.\"", 4.0)
	Hands.of(player).take(tin)
	sound("click", Vector3(0, 0.6, 0), -8.0, 0.7)


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = int(state) if int(state) > 0 else 6
	_show()
