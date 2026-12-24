extends Prop
## A plan of the gallery. A small lamp burns for each habitat whose lamps are on.

const CENTER := Vector3(0, 1.6, 0.056)
## Name and place on the plan, for each habitat in the order of the stops.
const SCENES: Array[Array] = [
	["Highlands", "Highlands", -0.44, 0.3], ["Mammoth Steppe", "Steppe", -0.44, 0.05], ["Coal Forest", "CoalSwamp", -0.44, -0.2],
	["Deep Sea", "DeepSea", -0.12, -0.36], ["Pine Barrens", "PineBarrens", 0.33, -0.23], ["Rooftop", "Rooftop", 0.33, -0.05], ["Office", "Office", 0.33, 0.3],
]

var _pins: Array[StandardMaterial3D] = []


func _ready() -> void:
	words("HABITATS OF THE WORLD", 0.075, CENTER + Vector3(0, 0.43, 0), Color("2a1c0c"), "deco")
	var line := "#5a4630 r1"
	for bar: Array in [[1.16, 0.006, 0.0, 0.37], [1.16, 0.006, 0.0, -0.46], [0.006, 0.83, -0.58, -0.045], [0.006, 0.83, 0.58, -0.045]]:
		box(Vector3(bar[0], bar[1], 0.002), CENTER + Vector3(bar[2], bar[3], 0), line)
	for i: int in SCENES.size():
		var spot := CENTER + Vector3(SCENES[i][2], SCENES[i][3], 0)
		var south := i == 3
		box(Vector3(0.36, 0.1, 0.002) if south else Vector3(0.2, 0.2 if i < 3 or i == 6 else 0.15, 0.002), spot, "#b8a982 r1")
		words(str(20 + i), 0.05, spot + Vector3(0, 0.012, 0.004), Color("2a1c0c"), "serif_bold")
		var side := 0.0 if south else (0.27 if i < 3 else -0.22)
		words(SCENES[i][0], 0.032, spot + Vector3(side, 0.082 if south else 0.0, 0.004), Color("3a2a1a"), "serif")
		var pin := Blocks.paint("#ffc060 g2").duplicate() as StandardMaterial3D
		part(Shapes.sphere(Vector3(0.018, 0.018, 0.012), pin, 10), spot + Vector3(0, -0.032, 0.004))
		_pins.append(pin)
	words("You are here", 0.03, CENTER + Vector3(0.02, 0.33, 0.004), Color("8a2a22"), "hand")
	_check()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_check)
	add_child(timer)


func _check() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"museum_dioramas"):
		for i: int in SCENES.size():
			if String(node.name).ends_with(String(SCENES[i][1])):
				var scene := node as MuseumDiorama
				_pins[i].emission_energy_multiplier = 2.0 if float(scene.hours[scene.hour][3]) > 0.0 else 0.0
				_pins[i].albedo_color = Color("ffc060") if _pins[i].emission_energy_multiplier > 0.0 else Color("4a3a24")
