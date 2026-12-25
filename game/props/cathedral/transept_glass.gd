class_name CathedralTranseptGlass
extends Prop
## A sandglass that keeps one minute of quiet. The origin is under its foot.

const SECONDS := 60.0
const HALF := 0.115

var running := 0.0 ## Seconds left.

var _glass: Node3D
var _top: MeshInstance3D
var _low: MeshInstance3D
var _thread: MeshInstance3D
var _use: Interactable
var _loop: AudioStreamPlayer3D
var _turning := false


func _ready() -> void:
	_glass = pivot(Vector3(0, HALF + 0.02, 0))
	for side: float in [-1.0, 1.0]:
		cylinder(0.062, 0.014, Vector3(0, side * HALF, 0), CathedralTransept.OAK, _glass)
	for i: int in 3:
		cylinder(0.005, HALF * 2.0, Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 0.052, CathedralTransept.OAK, _glass)
	var bulb: Array[Vector2] = []
	for i: int in 17:
		var y := lerpf(-HALF + 0.007, HALF - 0.007, i / 16.0)
		bulb.append(Vector2(0.005 + 0.037 * pow(sin(PI * clampf(absf(y) / (HALF - 0.004), 0.0, 1.0) * 0.86), 0.75), y))
	lathe(bulb, Vector3.ZERO, "#c8d8dc r0.05 a0.16", _glass)
	var sand := "#c9b27c r1"
	_top = lathe([Vector2(0, -1), Vector2(0.1, -0.96), Vector2(0.75, -0.4), Vector2(1, 0), Vector2(0.4, -0.04), Vector2(0, -0.12)], Vector3.ZERO, sand)
	_low = lathe([Vector2(1, 0), Vector2(0.9, 0.35), Vector2(0.4, 0.8), Vector2(0, 1)], Vector3.ZERO, sand)
	_thread = cylinder(0.0012, HALF * 0.9, Vector3(0, HALF * 0.55 + 0.02, 0), sand)
	_use = handle("Turn the sandglass", Vector3(0.16, 0.3, 0.16), Vector3(0, 0.14, 0), func(_player: Player) -> void: turn())
	_loop = loop("loop_cathedral_transept_sand", Vector3(0, 0.14, 0), -10.0, 5.0)
	_show()
	set_process(false)


func turn() -> void:
	if _turning:
		return
	_turning = true
	_top.hide()
	_low.hide()
	sound("cathedral_transept_turn", Vector3(0, 0.1, 0), -4.0)
	var spin := create_tween().set_trans(Tween.TRANS_SINE)
	spin.tween_property(_glass, ^"rotation:x", _glass.rotation.x + PI, 0.6)
	await spin.finished
	_turning = false
	running = SECONDS
	_loop.play()
	set_process(true)
	_show()


func _process(delta: float) -> void:
	running = maxf(running - delta, 0.0)
	_show()
	if running <= 0.0:
		_loop.stop()
		set_process(false)
		if CathedralTransept.is_near(self, 12.0):
			sound("cathedral_transept_bell_last", Vector3(0, 0.2, 0), -14.0, 1.5)
			Captions.say(self, "A minute has passed.", 3.0)
			fact("cathedral_quiet")


func _show() -> void:
	var left := running / SECONDS
	_top.visible = left > 0.01
	_low.visible = left < 0.99
	_thread.visible = running > 0.0
	var high := pow(left, 0.45)
	_top.scale = Vector3(0.036 * high + 0.002, 0.075 * high + 0.001, 0.036 * high + 0.002)
	_top.position.y = HALF + 0.022 + 0.075 * high
	var heap := pow(1.0 - left, 0.45)
	_low.scale = Vector3(0.034 * minf(heap * 1.3, 1.0) + 0.001, 0.055 * heap + 0.001, 0.034 * minf(heap * 1.3, 1.0) + 0.001)
	_low.position.y = 0.03
