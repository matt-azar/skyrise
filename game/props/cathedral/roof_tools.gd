class_name CathedralRoofTools
extends Prop
## The rack of mallets and chisels. Each can be taken, tapped with and hung up again.

const PLACES: Array[Vector3] = [Vector3(-0.62, 1.42, 0.09), Vector3(-0.4, 1.42, 0.09), Vector3(-0.12, 1.52, 0.09), Vector3(0.04, 1.52, 0.09), Vector3(0.2, 1.52, 0.09), Vector3(0.36, 1.52, 0.09), Vector3(0.52, 1.52, 0.09), Vector3(0.68, 1.52, 0.09)]

var _things: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in PLACES.size():
		var is_mallet := i < 2
		var thing := part(CathedralRoof.mallet() if is_mallet else CathedralRoof.chisel((i - 2) % 3), PLACES[i])
		thing.rotation = Vector3(PI, 0, 0) if is_mallet else Vector3(PI / 2.0, 0, 0)
		if is_mallet:
			thing.position.y += 0.1
		_things.append(thing)
		handle("Take the mallet" if is_mallet else "Take the chisel", Vector3(0.15, 0.32, 0.12), PLACES[i] + Vector3(0, -0.05, 0), _use.bind(i))


func _use(player: Player, which: int) -> void:
	var id: StringName = &"cathedral_mallet" if which < 2 else &"cathedral_chisel"
	if not _things[which].visible:
		if Hands.has(self, id):
			Hands.of(player).discard()
			_things[which].show()
			sound("cathedral_roof_tool", PLACES[which], -12.0, 0.9)
		return
	_things[which].hide()
	sound("cathedral_roof_tool", PLACES[which], -10.0)
	var mesh := _things[which].mesh
	var pose := Transform3D(Basis.from_euler(Vector3(-0.7, 0.2, 0.15) if which < 2 else Vector3(0.5, 0.6, 0.2)), Vector3(0.24, -0.34, -0.5))
	var made := CathedralRoof.held(id, "Mallet" if which < 2 else "Chisel", mesh, pose)
	made.verb = "Tap" if which < 2 else "Try the edge"
	made.on_use = func(by: Player) -> void:
		if made.id == &"cathedral_mallet":
			Sounds.play(by.camera, "cathedral_roof_chisel_1", Vector3(0.1, -0.2, -0.5), -10.0, 0.7)
		else:
			Captions.say(by, "Sharp enough. There is a grindstone if you doubt it.", 2.5)
	Hands.of(player).take(made)
