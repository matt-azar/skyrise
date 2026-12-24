extends Prop
## A drinking fountain. It fills whatever can be filled.

const SPOUT := Vector3(-0.1, 1.0, 0.16)

var _water: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	var path: Array[Vector3] = []
	for i: int in 11:
		var t := i / 10.0
		path.append(SPOUT + Vector3(t * 0.17, 0.075 * 4.0 * t * (1.0 - t) - 0.075 * t, 0.0))
	_water = tube(path, 0.0045, "#d8ecf4 r0.05 a0.55")
	_water.hide()
	_hiss = loop("loop_water_tap", SPOUT, -14.0, 9.0)
	GymOffer.add(self, Vector3(0.44, 0.34, 0.36), Vector3(0, 0.98, 0.17), func() -> String:
		var held := Hands.carried(self)
		return "Fill the " + held.title.to_lower() if held != null and held.data.has("water") else "Drink", _use)
	set_process(false)


func _use(player: Player) -> void:
	_left = 2.2
	_water.show()
	if not _hiss.playing:
		_hiss.play()
	set_process(true)
	var held := Hands.carried(self)
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled to the top.")
		return
	fact("gym_fountain")
	await get_tree().create_timer(0.7, false).timeout
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.1), -14.0, 1.2)
	Captions.say(self, "Cold enough to hurt your teeth. Perfect.", 2.4)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_water.hide()
		_hiss.stop()
		set_process(false)
