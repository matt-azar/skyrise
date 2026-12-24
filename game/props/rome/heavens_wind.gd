class_name RomeHeavensWind
extends Prop
## The wind machine: a drum of slats that turns under a strap of canvas. Its weight keeps it
## going once it is let run, and then the wind is heard all over Rome.

const AXLE := Vector3(0, 1.02, 0)
const RADIUS := 0.52

var running := false
var speed := 0.0

var _drum: Node3D
var _weight: Node3D
var _sound: AudioStreamPlayer3D
var _handle: Interactable
var _fallen := 0.0


func _enter_tree() -> void:
	add_to_group(&"rome_heavens_wind")


func _ready() -> void:
	_drum = pivot(AXLE)
	for i: int in 16:
		var angle := TAU * i / 16.0
		var slat := box(Vector3(0.075, 0.035, 0.92), Vector3(cos(angle), sin(angle), 0) * RADIUS, "rome_timber_moving", _drum)
		slat.rotation.z = angle
	for z: float in [-0.4, 0.4]:
		var rim: Array[Vector3] = []
		for i: int in 25:
			rim.append(Vector3(cos(TAU * i / 24.0) * 0.47, sin(TAU * i / 24.0) * 0.47, z))
		tube(rim, 0.03, "#5a3a22 r0.7", _drum)
		for i: int in 3:
			var spoke := box(Vector3(0.94, 0.05, 0.035), Vector3(0, 0, z), "#5a3a22 r0.7", _drum)
			spoke.rotation.z = PI * i / 3.0
	var axle := cylinder(0.035, 1.3, Vector3.ZERO, "#34322f r0.6 m0.6", _drum)
	axle.rotation.x = PI / 2.0
	RomeHeavensKit.bar(self, Vector3(0, 0, 0.64), Vector3(0.24, 0, 0.64), Vector2(0.05, 0.03), "#34322f r0.6 m0.6", _drum)
	var grip := cylinder(0.022, 0.16, Vector3(0.22, 0, 0.73), "#8a5a34 r0.5", _drum)
	grip.rotation.x = PI / 2.0
	RomeHeavensKit.merge(_drum)
	_weight = pivot(Vector3(0.86, 1.62, 0))
	cylinder(0.008, 1.7, Vector3(0, 0.95, 0), "#9a835c r0.95", _weight)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.2), Vector2(0.09, -0.19), Vector2(0.115, -0.05), Vector2(0.09, 0.08), Vector2(0.03, 0.13), Vector2(0.05, 0.17), Vector2(0, 0.17)]), Blocks.material("rome_canvas")), Vector3.ZERO, _weight)
	_sound = loop("loop_rome_heavens_wind", AXLE, -6.0, 22.0)
	_handle = handle("", Vector3(1.1, 1.1, 0.5), AXLE + Vector3(0, 0, 0.5), func(_player: Player) -> void: work(not running))
	remember()
	_show()
	set_process(false)


## Lets it run, or puts the brake on. `kept` is for a wind that stays after the player goes.
func work(now: bool, kept := true) -> void:
	running = now
	sound("rome_heavens_rope" if now else "rome_heavens_thunk", AXLE, -8.0)
	_show()
	var heavens := RomeHeavens.of(self)
	if heavens != null and kept:
		heavens.set_running(&"wind", now)


func _show() -> void:
	_handle.prompt = "Stop the wind" if running else "Let the wind run"
	if running:
		set_process(true)
		if not _sound.playing:
			_sound.play()


func _process(delta: float) -> void:
	speed = move_toward(speed, 1.0 if running else 0.0, delta * (0.9 if running else 0.6))
	if not RomeHeavensKit.is_near(self, 40.0):
		_sound.stop()
		return
	if not _sound.playing:
		_sound.play()
	_sound.volume_db = linear_to_db(maxf(speed, 0.001)) - 6.0
	_sound.pitch_scale = 0.75 + 0.27 * speed
	_drum.rotation.z -= speed * 4.4 * delta
	_fallen = fposmod(_fallen + speed * delta * 0.02, 1.0) if running else move_toward(_fallen, 0.0, delta * 0.4)
	_weight.position.y = 1.62 - 1.2 * _fallen
	if speed <= 0.0 and _fallen <= 0.0:
		_sound.stop()
		set_process(false)


func capture() -> Dictionary:
	return {"running": running}


func restore(state: Dictionary) -> void:
	running = bool(state.get("running", running))
	speed = 1.0 if running else 0.0
	_show()
