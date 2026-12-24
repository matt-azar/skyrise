extends Prop
## The bench where the crates were marked: a rack of stencils, three cans and a board to try on.

const WORDS: Array[String] = ["FRAGILE", "THIS SIDE UP", "ALSO THIS SIDE UP", "PROBABLY FINE", "DO NOT THANK", "MOSTLY AIR", "HELLO", "NOT A DOOR"]
const PAINTS: Array[Array] = [["black", "2a231d"], ["red", "8a2f26"], ["green", "3f5a3c"]]
const KEPT := 6

var choice := 0
var paint := 0
var marks: Array = [] ## [word, paint, turn]

var _plate: Label3D
var _labels: Array[Label3D] = []
var _nozzle: Node3D
var _can: MeshInstance3D
var _coat: StandardMaterial3D
var _spray: Interactable
var _cans: Interactable


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	art.box(Vector3(0.74, 0.46, 0.02), Vector3(0.28, 1.15, -0.235), "lab_files_pine", Vector3(-9, 0, 0))
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(0.74, 0.05, 0.012), Vector3(0.28, 1.15 + side * 0.2, -0.221 - side * 0.033), "lab_files_pine_dark", Vector3(-9, 0, 0))
	art.rounded(Vector3(0.36, 0.004, 0.13), 0.001, Vector3(0.28, 0.914, 0.12), "#c9b98a r0.7")
	for i: int in 5: # The others, leaning in their rack
		art.box(Vector3(0.24, 0.1, 0.003), Vector3(-0.3, 0.965, -0.05 + i * 0.022), ["#c9b98a r0.7", "#b9a878 r0.7"][i % 2], Vector3(-16, 0, 0))
	art.box(Vector3(0.28, 0.02, 0.15), Vector3(-0.3, 0.92, 0.0), "lab_files_pine_dark")
	part(art.build(), Vector3.ZERO)
	_plate = words("", 0.04, Vector3(0.28, 0.918, 0.12), Color("2a231d"), "sign")
	_plate.rotation.x = -PI / 2
	_nozzle = pivot(Vector3(0.62, 0.912, 0.12))
	var can := BowlingAssembly.new()
	can.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.034, 0.13), Vector2(0.02, 0.15), Vector2(0.0, 0.15)], Vector3.ZERO, "#b4b8b9 r0.35 m0.8", Vector3.ZERO, 18)
	can.cylinder(0.009, 0.02, Vector3(0, 0.16, 0), "#e4dfcd r0.5", Vector3.ZERO, 10)
	part(can.build(), Vector3.ZERO, _nozzle)
	_can = cylinder(0.0345, 0.08, Vector3(0, 0.065, 0), "#26201c r0.5", _nozzle)
	_coat = LabFilesKit.own_paint(_can, Color("2a231d"))
	for i: int in KEPT:
		var label := words("", 0.06, Vector3(0.28 + [0.0, -0.1, 0.12, -0.04, 0.08, -0.12][i], 1.27 - i * 0.05, -0.2085 - (0.12 - i * 0.05) * 0.158 + i * 0.0006), Color.BLACK, "sign")
		label.rotation.x = deg_to_rad(-9.0)
		label.shaded = true
		_labels.append(label)
	handle("Next stencil", Vector3(0.3, 0.14, 0.18), Vector3(-0.3, 0.97, 0.0), func(_player: Player) -> void:
		choice = (choice + 1) % WORDS.size()
		sound("lab_files_slide_change", Vector3(-0.3, 1, 0), -12.0, 1.4)
		_show()).name = "Stencils"
	_cans = handle("Change the paint", Vector3(0.28, 0.18, 0.1), Vector3(-0.535, 0.99, -0.18), func(_player: Player) -> void:
		paint = (paint + 1) % PAINTS.size()
		sound("lab_files_tin", Vector3(-0.5, 1, 0), -14.0, 1.4)
		_show())
	_cans.name = "Paints"
	_spray = handle("", Vector3(0.76, 0.5, 0.12), Vector3(0.28, 1.15, -0.2), _press)
	_spray.name = "Board"
	_show()
	Blocks.light_from_probes(self)


func _press(_player: Player) -> void:
	marks.append([choice, paint, randf_range(-0.09, 0.09)])
	if marks.size() > KEPT: # Somebody turns the board over.
		marks = [marks[-1]]
	sound("lab_files_spray", Vector3(0.28, 1.15, -0.1), -6.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_nozzle, "position", Vector3(0.05, 1.12, -0.02), 0.2)
	tween.tween_property(_nozzle, "position", Vector3(0.5, 1.12, -0.02), 0.7)
	tween.tween_callback(_show)
	tween.tween_property(_nozzle, "position", Vector3(0.62, 0.912, 0.12), 0.3)


func _show() -> void:
	_plate.text = WORDS[choice]
	_spray.prompt = "Spray " + WORDS[choice]
	_coat.albedo_color = Color(PAINTS[paint][1])
	_coat.emission_energy_multiplier = 0.0
	_cans.prompt = "Use %s paint" % PAINTS[(paint + 1) % PAINTS.size()][0]
	for i: int in KEPT:
		_labels[i].visible = i < marks.size()
		if i < marks.size():
			var mark: Array = marks[i]
			_labels[i].text = WORDS[int(mark[0])]
			_labels[i].modulate = Color(PAINTS[int(mark[1])][1], 0.88)
			_labels[i].rotation.z = float(mark[2])


func capture() -> Variant:
	return {"choice": choice, "paint": paint, "marks": marks}


func restore(state: Variant) -> void:
	choice = int(state.choice)
	paint = int(state.paint)
	marks = state.marks
	_show()
