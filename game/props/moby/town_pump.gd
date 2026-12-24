class_name MobyTownPump
extends Prop
## The town pump. The first strokes only bring up air. The spout is toward +X, over the trough.

const PRIME := 3
const FLOW_SECONDS := 2.6
const SPOUT := Vector3(0.37, 0.78, 0)

var strokes := 0

var _lever: Node3D
var _stream: MeshInstance3D
var _water: AudioStreamPlayer3D
var _handle: Interactable
var _left := 0.0
var _busy := false


func _ready() -> void:
	_lever = pivot(Vector3(-0.1, 1.16, 0))
	var made := BowlingAssembly.new()
	var iron := "#26282a r0.6 m0.6"
	made.tube([Vector3(0.12, 0.02, 0), Vector3(-0.06, 0.03, 0), Vector3(-0.3, -0.12, 0), Vector3(-0.38, -0.42, 0), Vector3(-0.44, -0.5, 0)], 0.016, iron)
	made.cylinder(0.022, 0.1, Vector3.ZERO, iron, Vector3(90, 0, 0))
	made.ball(Vector3.ONE * 0.05, Vector3(-0.445, -0.51, 0), iron)
	part(made.build(), Vector3.ZERO, _lever)
	_stream = lathe([Vector2(0.02, 0), Vector2(0.013, 0.12), Vector2(0.015, 0.36), Vector2(0, 0.36)], SPOUT - Vector3(0, 0.36, 0), "#8fa6b2 r0.05 a0.55")
	_stream.hide()
	_water = loop("loop_moby_town_water", SPOUT, -8.0, 12.0)
	_handle = handle("Work the pump", Vector3(0.62, 0.9, 0.34), Vector3(-0.2, 1.0, 0), _pump)
	set_process(false)
	Blocks.light_from_probes(self)


func is_running() -> bool:
	return _left > 0.0


func _pump(player: Player) -> void:
	if _busy:
		return
	_busy = true
	strokes += 1
	sound("moby_town_pump", Vector3(0, 1.1, 0), -4.0, randf_range(0.95, 1.05))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lever, "rotation:z", 0.75, 0.32)
	tween.tween_property(_lever, "rotation:z", 0.0, 0.36)
	await get_tree().create_timer(0.4, false).timeout
	_busy = false
	if strokes < PRIME:
		if strokes == 1:
			Captions.say(self, "Air.")
		return
	_left = FLOW_SECONDS
	_stream.show()
	if not _water.playing:
		_water.play()
	set_process(true)
	var held := Hands.carried(self)
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled to the top.")
	elif strokes == PRIME:
		Captions.say(self, "Fresh water. The last for three years, or so the ship’s list says.")


func _process(delta: float) -> void:
	_left -= delta
	_stream.scale = Vector3(1, 1, 1) * Vector3(minf(1.0, _left * 1.6 + 0.2), 1, minf(1.0, _left * 1.6 + 0.2))
	if _left <= 0.0:
		_left = 0.0
		_stream.hide()
		_water.stop()
		strokes = mini(strokes, PRIME) - 1 # It keeps its prime for a while.
		set_process(false)
