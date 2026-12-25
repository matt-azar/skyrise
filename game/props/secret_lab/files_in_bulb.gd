extends LabFilesInside
## A light bulb that is lit, and is not connected to anything.

var is_here := true
var _bulb: Node3D
var _take: Interactable


func fill() -> void:
	straw(70, 0.12)
	_bulb = _made()
	_bulb.position = Vector3(-0.08, 0.14, 0.1)
	_bulb.rotation = Vector3(0, 0.5, 1.25)
	add_child(_bulb)
	paper("bulb_tag", Vector3(0.2, 0.125, 0.12), 0.15)
	_take = use("", Vector3(0.2, 0.16, 0.18), Vector3(-0.06, 0.16, 0.1), func(player: Player) -> void:
		if Hands.has(self, "lab_files_bulb"):
			var held := Hands.of(player).give()
			held.queue_free()
			is_here = true
		elif is_here:
			is_here = false
			_give(player)
		else:
			is_here = true # Whatever was put down elsewhere comes back.
		_show())
	_show()


func _give(player: Player) -> void:
	var held := Held.new(&"lab_files_bulb", "Light bulb", Vector3(0.07, 0.11, 0.07))
	held.add_child(_made())
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.16, -0.18, -0.38))
	Hands.of(player).take(held)


static func _made() -> Node3D:
	var node := MeshInstance3D.new()
	var art := LabFilesArt.new()
	art.lathe([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.013, 0.006), Vector2(0.0135, 0.01), Vector2(0.0125, 0.012), Vector2(0.0135, 0.015), Vector2(0.0125, 0.018), Vector2(0.0135, 0.021), Vector2(0.0125, 0.026)], Vector3.ZERO, "#b08d4a r0.35 m0.85", Vector3.ZERO, 16)
	art.lathe([Vector2(0.0125, 0.026), Vector2(0.018, 0.045), Vector2(0.029, 0.065), Vector2(0.031, 0.08), Vector2(0.024, 0.098), Vector2(0.0, 0.108)], Vector3.ZERO, "#fff0cc g4", Vector3.ZERO, 20)
	node.mesh = art.build()
	return node


func _show() -> void:
	_bulb.visible = is_here
	_take.prompt = "Put the bulb back" if not is_here and Hands.has(self, "lab_files_bulb") else "Take the bulb"
