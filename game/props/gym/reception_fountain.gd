extends Prop
## A drinking fountain. Lean on the bar and drink, or fill something.

var _water: MeshInstance3D
var _run: AudioStreamPlayer3D
var _until := 0


func _ready() -> void:
	var arc: Array[Vector3] = []
	for i: int in 13:
		var along := i / 12.0
		arc.append(Vector3(-0.13 + along * 0.2, 0.98 + 0.28 * along * (1.0 - along) - 0.045 * along, 0.215))
	_water = tube(arc, 0.0055, "#d8ecf4 r0.05 a0.6")
	_water.hide()
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.24, 0.05, 0.02), 0.008, Vector3(0, 0.88, 0.405), GymClub.COBALT)
	made.text("COLD", 0.028, Vector3(0, 0.88, 0.4155), GymClub.WHITE, "round")
	part(made.build(), Vector3.ZERO)
	_run = loop("loop_water_tap", Vector3(0, 0.95, 0.2), -16.0, 10.0)
	handle("Drink", Vector3(0.44, 0.34, 0.42), Vector3(0, 1.0, 0.22), _drink)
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
	_until = Time.get_ticks_msec() + 2600
	_water.show()
	if not _run.playing:
		_run.play()
	set_process(true)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > _until:
		_water.hide()
		_run.stop()
		set_process(false)
