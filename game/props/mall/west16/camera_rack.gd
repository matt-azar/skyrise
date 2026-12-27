extends Prop
## A spinner of disposable cameras. They are free. Printing is not mentioned.

const Disposable := preload("res://game/props/mall/west16/disposable.gd")

var _spinner: Node3D


func _ready() -> void:
	_spinner = pivot(Vector3.ZERO)
	var look := {"#f0b040 r0.5": SurfaceTool.new(), "#d86c9c r0.5": SurfaceTool.new(), "#1d1f24 r0.3": SurfaceTool.new()}
	for id: String in look:
		look[id].begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in 4:
		for side: int in 4:
			for column: int in 2:
				var turn := Basis(Vector3.UP, side * PI / 2.0)
				var at := turn * Vector3((column - 0.5) * 0.15, 0.78 + row * 0.2, 0.17)
				look["#f0b040 r0.5"].append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.12, 0.07, 0.035), "#f0b040 r0.5")), 0, Transform3D(turn, at))
				look["#d86c9c r0.5"].append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.122, 0.024, 0.037), "#d86c9c r0.5")), 0, Transform3D(turn, at - Vector3(0, 0.02, 0)))
				look["#1d1f24 r0.3"].append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.03, 0.03, 0.04), "#1d1f24 r0.3")), 0, Transform3D(turn, at + turn * Vector3(0, 0.0, 0.002)))
	var whole := ArrayMesh.new()
	for id: String in look:
		look[id].set_material(Blocks.material(id))
		look[id].commit(whole)
	part(whole, Vector3.ZERO, _spinner)
	handle("Take a camera", Vector3(0.44, 0.82, 0.44), Vector3(0, 1.08, 0), func(player: Player) -> void:
		create_tween().tween_property(_spinner, "rotation:y", _spinner.rotation.y + PI / 2.0, 0.7).set_trans(Tween.TRANS_SINE)
		sound("museum_ratchet", Vector3(0, 1, 0), -14.0)
		if Hands.has(self, Disposable.ID):
			Captions.say(self, "You already have one.")
			return
		Hands.of(player).take(Disposable.make())
		Captions.say(self, "It holds twelve pictures. Bring it back here to have them printed."))
