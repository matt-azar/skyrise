class_name CathedralCryptTap
extends Prop
## The brass tap over the baptistery's stone basin. It fills the ewer, or runs into the basin.

const SPOUT := Vector3(0, 1.13, 0.215)
const FALL := 0.32
const METAL := "#a8843f r0.32 m0.9"

var running := false

var _stream: MeshInstance3D
var _wheel: Node3D
var _hiss: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	# A pipe comes out of the wall under a round plate, and turns down over the bowl.
	lathe([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.046, 0.006), Vector2(0.030, 0.014), Vector2(0.018, 0.018), Vector2(0, 0.018)], Vector3(0, 1.22, 0.012), METAL).rotation.x = PI / 2.0
	tube([Vector3(0, 1.22, 0.012), Vector3(0, 1.22, 0.09), Vector3(0, 1.222, 0.16), Vector3(0, 1.212, 0.20), Vector3(0, 1.18, 0.215), Vector3(0, 1.14, 0.215)], 0.013, METAL)
	lathe([Vector2(0.012, 0), Vector2(0.018, 0.002), Vector2(0.018, 0.022), Vector2(0.013, 0.026)], SPOUT, METAL)
	lathe([Vector2(0.018, 0), Vector2(0.022, 0.006), Vector2(0.022, 0.03), Vector2(0.012, 0.038), Vector2(0.008, 0.062), Vector2(0, 0.062)], Vector3(0, 1.225, 0.11), METAL)
	_wheel = pivot(Vector3(0, 1.288, 0.11))
	for turned: float in [0.0, PI / 2.0]:
		var bar := tube([Vector3(-0.034, 0, 0), Vector3(0, 0.002, 0), Vector3(0.034, 0, 0)], 0.0055, METAL, _wheel)
		bar.rotation.y = turned
		for side: float in [-1.0, 1.0]:
			ball(0.0085, Vector3(side * 0.036 * cos(turned), 0, -side * 0.036 * sin(turned)), METAL, _wheel)
	ball(0.010, Vector3(0, 0.003, 0), METAL, _wheel)
	cylinder(0.030, 0.004, Vector3(0, 0.806, 0.13), METAL) # The drain
	_stream = cylinder(0.006, FALL, SPOUT + Vector3(0, -FALL / 2.0, 0), "#d8ecf4 r0.05 a0.5")
	_stream.hide()
	_hiss = loop("loop_water_tap", SPOUT, -12.0, 12.0)
	_handle = handle("Turn on the tap", Vector3(0.36, 0.40, 0.30), Vector3(0, 1.12, 0.16), func(player: Player) -> void:
		var held := Hands.carried(self)
		if held == null or not held.data.has("water"):
			_run(not running)
			return
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		_run(true)
		Captions.say(self, "The %s is full." % held.title.to_lower())
		await get_tree().create_timer(1.8, false).timeout
		_run(false))


func _run(now: bool) -> void:
	running = now
	_stream.visible = now
	create_tween().tween_property(_wheel, "rotation:y", 2.4 if now else 0.0, 0.4)
	if now:
		_hiss.play()
	else:
		_hiss.stop()


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	if held != null and held.data.has("water") and not running:
		_handle.prompt = "Fill the " + held.title.to_lower()
	else:
		_handle.prompt = "Turn off the tap" if running else "Turn on the tap"
