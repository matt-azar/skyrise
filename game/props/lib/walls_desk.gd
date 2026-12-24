class_name LibWallsDesk
extends Prop
## Augusta's desk. Its four drawers open.

const OUT := 0.26
const SAID: Array[String] = ["Pencils, all sharp.", "Spectacles. Reading, distance, and judging.", "String, too short to use, labeled as such.", "Tickets for readers who have not come in yet."]

var open_drawers: Array = [false, false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 4:
		var drawer := pivot(Vector3(-0.5 if i % 2 == 0 else 0.5, 0.33 if i < 2 else 0.14, 0.328))
		var wood: Array[Array] = [[Ironwork.box(Vector3(0.33, 0.17, 0.02), 0.005, "lib_oak_dark_loose"), Vector3(0, 0.09, 0.012)], [Ironwork.box(Vector3(0.28, 0.12, 0.012), 0.004, "lib_oak_loose"), Vector3(0, 0.09, 0.021)],
			[Ironwork.box(Vector3(0.3, 0.01, 0.3), 0.0, "lib_oak_loose"), Vector3(0, 0.02, -0.15)], [Ironwork.box(Vector3(0.01, 0.1, 0.3), 0.0, "lib_oak_loose"), Vector3(-0.145, 0.07, -0.15)], [Ironwork.box(Vector3(0.01, 0.1, 0.3), 0.0, "lib_oak_loose"), Vector3(0.145, 0.07, -0.15)],
			[Ironwork.rod(Vector3(0, 0.09, 0.02), Vector3(0, 0.09, 0.045), 0.012, "lib_brass_loose", 10), Vector3.ZERO]]
		match i:
			0:
				for k: int in 5:
					wood.append([Ironwork.rod(Vector3(-0.09 + k * 0.035, 0.03, -0.24), Vector3(-0.08 + k * 0.033, 0.03, -0.07), 0.0035, "#c9a040 r0.5", 6), Vector3.ZERO])
			1:
				for k: int in 6:
					var angle := PI * 2.0 * k / 6.0
					for side: float in [-0.03, 0.03]:
						wood.append([Ironwork.rod(Vector3(side + cos(angle) * 0.022, 0.032, -0.15 + sin(angle) * 0.022), Vector3(side + cos(angle + 1.05) * 0.022, 0.032, -0.15 + sin(angle + 1.05) * 0.022), 0.0016, "lib_brass_loose", 5), Vector3.ZERO])
			2:
				wood.append([Shapes.sphere(Vector3(0.08, 0.07, 0.08), Blocks.material("#b9a67c r0.95"), 12), Vector3(0.03, 0.06, -0.16)])
			3:
				wood.append([Ironwork.box(Vector3(0.09, 0.05, 0.14), 0.002, "#d9c9a0 r0.95"), Vector3(-0.02, 0.05, -0.15)])
		part(Ironwork.join(wood), Vector3.ZERO, drawer)
		_drawers.append(drawer)
		_handles.append(handle("Open the drawer", Vector3(0.33, 0.17, 0.07), Vector3(0, 0.09, 0.03), func(_player: Player) -> void: _slide(i), drawer))
	remember()


func _slide(which: int) -> void:
	open_drawers[which] = not open_drawers[which]
	sound("lib_walls_drawer", _drawers[which].position, -10.0, 1.0 if open_drawers[which] else 0.9)
	create_tween().tween_property(_drawers[which], ^"position:z", 0.328 + (OUT if open_drawers[which] else 0.0), 0.45).set_trans(Tween.TRANS_SINE)
	_handles[which].prompt = "Shut the drawer" if open_drawers[which] else "Open the drawer"
	if open_drawers[which]:
		Captions.say(self, SAID[which], 2.6)


func capture() -> Variant:
	return open_drawers


func restore(state: Variant) -> void:
	for i: int in 4:
		open_drawers[i] = bool((state as Array)[i])
		_drawers[i].position.z = 0.328 + (OUT if open_drawers[i] else 0.0)
		_handles[i].prompt = "Shut the drawer" if open_drawers[i] else "Open the drawer"
