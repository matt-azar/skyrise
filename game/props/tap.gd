extends Prop
## A faucet over a sink. It fills anything held under it that can be filled.

const MODEL := "res://art/models/tap/tap.glb"

@export var spout := Vector3(0, 1.12, 0.05)
@export var fall := 0.2

var running := false

var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	MadeModel.add(self, MODEL, "tap", spout)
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
