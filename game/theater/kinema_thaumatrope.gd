class_name KinemaThaumatrope
extends Prop
## A card on two twisted strings. Wind it up and let go: it spins one way, then
## the other, and while it is fast enough the bird is in the cage.

const MIDDLE := Vector3(0, 1.27, 0)
const RADIUS := 0.1
const TIGHT := 15.0 # Turns.
const WINDING := 6.0 # Turns a second.
const SWING := 1.75 # Seconds from one end to the other.
const DRAG := 0.16

## Turns of twist in the strings, and how fast it changes.
var twist := 0.0
var speed := 0.0

var _stand: PropStation
var _card: MeshInstance3D
var _ghost: MeshInstance3D
var _seen: ShaderMaterial
var _strings: Node3D
var _hum: AudioStreamPlayer3D
var _wound := false


func _ready() -> void:
	var real := KinemaSpinner.paint("kinema_thaumatrope", "thaumatrope.jpg")
	_card = part(KinemaSpinner.quad(Vector2.ONE * RADIUS * 2.0, real), MIDDLE)
	_seen = KinemaSpinner.paint("kinema_thaumatrope", "thaumatrope.jpg")
	_seen.set_shader_parameter(&"card", 0.0)
	_ghost = part(KinemaSpinner.quad(Vector2.ONE * RADIUS * 2.0, _seen), MIDDLE)
	_ghost.hide()
	_strings = pivot(MIDDLE)
	for side: float in [-1.0, 1.0]:
		for lay: float in [-1.0, 1.0]: # Two strands wound round each other.
			var path: Array[Vector3] = []
			for i: int in 25:
				var along := i / 24.0
				var angle := along * TAU * 3.0 + (0.0 if lay > 0.0 else PI)
				path.append(Vector3(side * lerpf(RADIUS - 0.004, 0.225, along), sin(angle) * 0.0022, cos(angle) * 0.0022))
			tube(path, 0.0012, "#7a2018 r0.9", _strings)
	_stand = station("Twirl the thaumatrope", "Hold [E] to wind the strings, then let go", Vector3(0.5, 0.3, 0.16), MIDDLE, MIDDLE + Vector3(0, 0.05, 0.42), MIDDLE)
	_stand.field_of_view = 40.0
	_stand.finished.connect(func() -> void: _wound = false)
	_hum = loop("loop_kinema_spin", MIDDLE, -20.0, 5.0)
	lamp(Vector3(0.05, 1.7, 0.32), Color(1.0, 0.86, 0.66), 0.45, 1.4)
	Blocks.light_from_probes(self)


## 0 while each side can be seen, 1 when the two are one picture.
func joined() -> float:
	return smoothstep(2.5, 5.5, absf(speed))


func _process(delta: float) -> void:
	if _stand.is_held():
		var before := twist
		twist = move_toward(twist, TIGHT, WINDING * delta)
		if floori(twist) != floori(before):
			sound("foley_ratchet" if twist > TIGHT * 0.8 else "tile", MIDDLE, -30.0, 1.6 + twist * 0.05)
		speed = 0.0
		_wound = true
	elif twist == 0.0 and speed == 0.0:
		return
	else:
		if _wound:
			_wound = false
			sound("page", MIDDLE, -18.0, 1.8)
			fact("thaumatrope")
		var stiff := pow(PI / SWING, 2.0)
		speed += -twist * stiff * delta # The speed first, or the swing would grow.
		speed *= exp(-DRAG * delta)
		twist += speed * delta
		if absf(speed) < 0.12 and absf(twist) < 0.06:
			speed = 0.0
			twist = 0.0
	_show()


func _show() -> void:
	var together := joined()
	_card.rotation.x = twist * TAU
	_strings.rotation.x = twist * TAU
	_card.visible = together <= 0.02
	_ghost.visible = together > 0.02
	_seen.set_shader_parameter(&"both", together)
	_seen.set_shader_parameter(&"flutter", 1.0 if fposmod(twist + 0.25, 1.0) > 0.5 else 0.0)
	if absf(speed) < 0.6:
		_hum.stop()
	else:
		if not _hum.playing:
			_hum.play()
		_hum.pitch_scale = clampf(absf(speed) / 9.0, 0.5, 2.8)
		_hum.volume_db = -20.0 + linear_to_db(clampf(absf(speed) / 16.0, 0.02, 1.0))
