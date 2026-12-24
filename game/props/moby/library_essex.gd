extends Prop
## A builder's half-model of the Essex on a board: only one side of her, which is
## all that was needed afterward.

const LONG := 1.5


func _ready() -> void:
	var hull := "#7a5a3a r0.45"
	var rings: Array[Array] = [[-0.75, 0.05, 0.075, 0.075, 2.6], [-0.68, 0.015, 0.12, 0.115, 2.6], [-0.5, -0.01, 0.145, 0.145, 2.8], [-0.2, -0.02, 0.155, 0.16, 3.2], [0.2, -0.02, 0.155, 0.16, 3.2], [0.5, -0.01, 0.15, 0.14, 2.8], [0.66, 0.01, 0.14, 0.085, 2.4], [0.75, 0.04, 0.12, 0.02, 2.2]]
	var pieces: Array[Array] = [[MobyLibraryShapes.loft(rings, hull, 14, true), Vector3.ZERO],
		[Ironwork.box(Vector3(1.38, 0.02, 0.02), 0.0, "#54402c r0.7"), Vector3(0.0, -0.18, 0.012)],
		[Ironwork.box(Vector3(1.2, 0.012, 0.012), 0.004, "#d8caa6 r0.7"), Vector3(-0.02, 0.05, 0.158)],
	]
	for i: int in 3:
		var x: float = [0.42, 0.0, -0.45][i]
		pieces.append([Ironwork.rod(Vector3(x, 0.12, 0.03), Vector3(x, [0.42, 0.46, 0.36][i], 0.03), 0.011, "#8f7a55 r0.7"), Vector3.ZERO])
	pieces.append([Ironwork.rod(Vector3(0.7, 0.13, 0.02), Vector3(0.92, 0.22, 0.02), 0.01, "#8f7a55 r0.7"), Vector3.ZERO])
	part(Ironwork.join(pieces, "moby_library_essex"), Vector3.ZERO)
	handle("Look at the half-model", Vector3(1.9, 0.75, 0.25), Vector3(0, 0.08, 0.1), func(_player: Player) -> void:
		sound("moby_library_ivory", Vector3.ZERO, -16.0, 0.6)
		Captions.say(self, "The Essex, of Nantucket. The other half was not required."))
