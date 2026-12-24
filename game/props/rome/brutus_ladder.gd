extends Prop
## A picking ladder against the apple tree. "Lowliness is young ambition's ladder": the
## player goes up a rung at a time, facing it, and at the top turns round to the clouds.
## The rungs face +Z, and the tree is behind.

const RUNGS := 7
const RISE := 0.29
const LEAN := 0.26 # Radians.
const LOW := 1.55
const UP_TO := 3.32

var station_: PropStation
var rung := 0
var picked := 0

var _at := 0.0
var _turned := 0.0
var _voice: Voice
var _apple: MeshInstance3D


func _ready() -> void:
	station_ = station("Climb the ladder", "", Vector3(0.5, 1.9, 0.3), Vector3(0, 1.0, 0.16), Vector3(0, LOW, 0.62), Vector3(0, LOW, -1))
	station_.pressed.connect(_pressed)
	station_.began.connect(_start)
	station_.finished.connect(func() -> void: set_process(false))
	_voice = Voice.add_to(self, Vector3(0, 2.0, 0.3), -5.0)
	_apple = RomeBrutusModels.add(self, "fruit_apple", Vector3(0.27, 2.66, 0.12))
	set_process(false)


func _start() -> void:
	rung = 0
	_at = 0.0
	_turned = 0.0
	_apple.visible = true
	station_.say_hint("[W]  Up a rung      [S]  Down      [Esc]  Jump down")
	set_process(true)


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") and not event.is_echo():
		climb(1)
	elif event.is_action_pressed(&"back") and not event.is_echo():
		climb(-1)
	elif event.is_action_pressed(&"fire") and not event.is_echo() and rung == RUNGS and _apple.visible:
		_apple.visible = false
		picked += 1
		sound("rome_brutus_pluck", _apple.position, -8.0)
		RomeBrutusFruit.give(station_.player, "apple")
		station_.say_hint("[S]  Down      [Esc]  Jump down")


func climb(step: int) -> void:
	var before := rung
	rung = clampi(rung + step, 0, RUNGS)
	if rung == before:
		if rung == 0 and step < 0:
			station_.leave()
		return
	sound("creak", Vector3(0, rung * RISE, 0), -17.0, randf_range(1.2, 1.5))
	if rung == 2 and step > 0:
		_voice.speak("rome_brutus/ladder")
	elif rung == RUNGS:
		_voice.speak("rome_brutus/upmost")
		station_.say_hint("[Space]  Pick the apple      [S]  Down      [Esc]  Jump down")


func _process(delta: float) -> void:
	_at = lerpf(_at, rung, 1.0 - exp(-7.0 * delta))
	_turned = move_toward(_turned, 1.0 if rung == RUNGS else 0.0, delta * 0.55)
	var share := _at / RUNGS
	var eye := Vector3(0, lerpf(LOW, UP_TO, share), 0.62 - sin(LEAN) * _at * RISE)
	var turn := smoothstep(0.0, 1.0, _turned)
	# Up the rungs with the face to them, then right round, and up to the clouds.
	var way := Basis(Vector3.UP, turn * PI * 0.94) * Basis(Vector3.RIGHT, lerpf(0.22 * minf(share * 3.0, 1.0), 0.1, turn))
	station_.aim(global_transform * Transform3D(way, eye + Vector3(0, 0, turn * 0.12)))
