extends Prop
## A drinking fountain. It runs while you drink, and fills what you hold.

const SECONDS := 2.8

var _water: MeshInstance3D
var _lever: Node3D
var _run: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	var arc: Array[Vector3] = []
	for i: int in 13:
		var along := i / 12.0
		arc.append(Vector3(0, 0.915 + 0.24 * along * (1.0 - along) - 0.17 * along * along, 0.09 + along * 0.17))
	_water = tube(arc, 0.0055, "#d8ecf4 r0.05 a0.6")
	_water.hide()
	_lever = pivot(Vector3(0.05, 0.9, 0.05))
	var made := BowlingAssembly.new()
	made.cylinder(0.008, 0.05, Vector3.ZERO, HospitalFront.STEEL, Vector3(0, 0, 90), 10)
	made.rounded(Vector3(0.02, 0.012, 0.06), 0.005, Vector3(0.03, 0, 0.03), HospitalFront.COBALT)
	HospitalFront.still(_lever, made)
	words("COLD", 0.026, Vector3(0, 1.06, 0.032), Color("17307f"), "sign")
	_run = loop("loop_water_tap", Vector3(0, 0.9, 0.2), -16.0, 10.0)
	handle("Drink", Vector3(0.46, 0.4, 0.46), Vector3(0, 0.92, 0.23), _drink)
	set_process(false)


func _drink(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled to the top.")
	else:
		sound("glug", Vector3(0, 1.2, 0.4), -12.0, 1.1)
	_left = SECONDS
	_water.show()
	create_tween().tween_property(_lever, "rotation:x", 0.5, 0.12)
	if not _run.playing:
		_run.play()
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_water.hide()
		_run.stop()
		create_tween().tween_property(_lever, "rotation:x", 0.0, 0.2)
		set_process(false)
