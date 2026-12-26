extends Prop
## A faucet over a sink. It fills anything held under it that can be filled.

@export var spout := Vector3(0, 1.12, 0.05)
@export var fall := 0.2

var running := false

var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	_make_faucet()
	_stream = cylinder(0.006, fall, spout + Vector3(0, -fall / 2.0, 0), "#d8ecf4 r0.05 a0.5")
	_stream.hide()
	_hiss = loop("loop_water_tap", spout, -12.0, 12.0)
	_handle = handle("Turn on the tap", Vector3(0.34, 0.36, 0.3), spout + Vector3(0, -0.04, -0.08), func(_player: Player) -> void:
		var held := Hands.carried(self)
		if held != null and held.data.has("water"):
			held.data["water"] = 1.0
			sound("ice_drop", spout, -20.0, 0.5)
			Captions.say(self, "Filled to the top.")
			held.data["filled"] = true
			Hands.of(_player).describe()
			_run(true)
			await get_tree().create_timer(1.5, false).timeout
			_run(false)
			return
		_run(not running))


## A swan-necked spout on a plate, with a lever on each side.
func _make_faucet() -> void:
	var foot := spout + Vector3(0, -0.2, -0.16)
	var path: Array[Vector3] = [foot, foot + Vector3(0, 0.21, 0)]
	for i: int in 9: # Up, over, and down to the spout.
		var turn := PI * (i + 1) / 10.0
		path.append(foot + Vector3(0, 0.21 + sin(turn) * 0.095, 0.08 - cos(turn) * 0.08))
	path.append(spout)
	tube(path, 0.0105, "chrome").name = "Neck"
	lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.006), Vector2(0.018, 0.012), Vector2(0.015, 0.036), Vector2(0.0105, 0.044)], foot, "chrome")
	lathe([Vector2(0.009, -0.002), Vector2(0.0135, 0.0), Vector2(0.0135, 0.018), Vector2(0.0105, 0.02)], spout, "chrome")
	for side: float in [-1.0, 1.0]:
		var at := foot + Vector3(side * 0.1, 0, 0)
		lathe([Vector2(0, 0), Vector2(0.023, 0), Vector2(0.023, 0.005), Vector2(0.015, 0.011), Vector2(0.013, 0.03), Vector2(0.017, 0.034), Vector2(0.016, 0.046), Vector2(0, 0.05)], at, "chrome")
		tube([at + Vector3(0, 0.04, 0), at + Vector3(side * 0.02, 0.046, 0.012), at + Vector3(side * 0.045, 0.052, 0.026)], 0.0055, "chrome")


func _run(now: bool) -> void:
	running = now
	_stream.visible = now
	_handle.prompt = "Turn off the tap" if now else "Turn on the tap"
	if now:
		_hiss.play()
	else:
		_hiss.stop()


func _process(_delta: float) -> void:
	if not running:
		var held := Hands.carried(self)
		_handle.prompt = "Fill " + held.title.to_lower() if held != null and held.data.has("water") else "Turn on the tap"
