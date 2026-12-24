class_name RomeHeavensRain
extends Prop
## The rain box: dried peas in a long box full of pins, rocked on a post by its weight.

const AXLE := Vector3(0, 1.24, 0)
const TIP := 0.3 # Radians each way.

var running := false
var strength := 0.0

var _box: Node3D
var _sound: AudioStreamPlayer3D
var _handle: Interactable
var _swing := 0.0


func _enter_tree() -> void:
	add_to_group(&"rome_heavens_rain")


func _ready() -> void:
	_box = pivot(AXLE)
	box(Vector3(1.9, 0.03, 0.3), Vector3(0, -0.13, 0), "rome_timber_moving", _box)
	for z: float in [-0.14, 0.14]:
		box(Vector3(1.9, 0.27, 0.025), Vector3(0, 0, z), "rome_timber_moving", _box)
	for x: float in [-0.94, 0.94]:
		box(Vector3(0.03, 0.29, 0.3), Vector3(x, 0, 0), "#5a3a22 r0.7", _box)
		box(Vector3(0.05, 0.3, 0.32), Vector3(x * 0.6, 0, 0), "#34322f r0.6 m0.6", _box)
	for i: int in 9:
		box(Vector3(0.012, 0.05, 0.31), Vector3(-0.8 + i * 0.2, -0.03 + 0.07 * (i % 2), 0), "#b8923f r0.35 m0.9", _box)
	# A slot with wire over it, and the peas inside.
	box(Vector3(0.62, 0.1, 0.004), Vector3(0, -0.04, 0.153), "#17110d r0.9", _box)
	for i: int in 26:
		ball(0.011, Vector3(-0.29 + 0.0232 * i, -0.075 + 0.016 * (i * 7 % 3), 0.157), "#c9a85a r0.6", _box)
	for i: int in 7:
		box(Vector3(0.004, 0.1, 0.004), Vector3(-0.27 + 0.09 * i, -0.04, 0.166), "#34322f r0.6 m0.6", _box)
	RomeHeavensKit.merge(_box)
	_sound = loop("loop_rome_heavens_rain", AXLE, -8.0, 20.0)
	_handle = handle("", Vector3(1.9, 0.6, 0.76), AXLE, func(_player: Player) -> void: work(not running))
	remember()
	_show()
	set_process(false)


func work(now: bool, kept := true) -> void:
	running = now
	sound("rome_heavens_rope" if now else "rome_heavens_thunk", AXLE, -9.0)
	_show()
	var heavens := RomeHeavens.of(self)
	if heavens != null and kept:
		heavens.set_running(&"rain", now)


func _show() -> void:
	_handle.prompt = "Stop the rain" if running else "Rock the rain box"
	if running:
		set_process(true)


func _process(delta: float) -> void:
	strength = move_toward(strength, 1.0 if running else 0.0, delta * 1.4)
	if strength <= 0.0:
		_sound.stop()
		set_process(false)
	if not RomeHeavensKit.is_near(self, 40.0):
		_sound.stop()
		return
	if strength > 0.0 and not _sound.playing:
		_sound.play()
	_sound.volume_db = linear_to_db(maxf(strength, 0.001)) - 8.0
	_swing += delta * TAU / 3.2
	_box.rotation.z = sin(_swing) * TIP * strength


func capture() -> Dictionary:
	return {"running": running}


func restore(state: Dictionary) -> void:
	running = bool(state.get("running", running))
	strength = 1.0 if running else 0.0
	_show()
