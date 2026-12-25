extends HospitalChildrenProp
## A music box over the crib with whales and stars. Wound up, it turns and plays
## Brahms's lullaby, a little slower each time round. The origin is the hook above.

## Half steps above C, and beats.
const TUNE: Array[Vector2] = [Vector2(4, 0.5), Vector2(4, 0.5), Vector2(7, 1.5), Vector2(4, 0.5), Vector2(4, 1), Vector2(7, 2), Vector2(4, 0.5), Vector2(7, 0.5),
	Vector2(12, 1), Vector2(11, 1.5), Vector2(9, 0.5), Vector2(9, 1), Vector2(7, 1), Vector2(2, 0.5), Vector2(4, 0.5), Vector2(5, 1), Vector2(2, 1), Vector2(2, 0.5), Vector2(4, 0.5),
	Vector2(5, 2), Vector2(2, 0.5), Vector2(5, 0.5), Vector2(11, 0.5), Vector2(9, 0.5), Vector2(7, 1), Vector2(11, 1), Vector2(12, 2), Vector2(0, 0.5), Vector2(0, 0.5),
	Vector2(12, 2), Vector2(9, 0.5), Vector2(5, 0.5), Vector2(7, 2), Vector2(4, 0.5), Vector2(0, 0.5), Vector2(5, 1), Vector2(7, 1), Vector2(9, 1), Vector2(7, 2), Vector2(0, 0.5), Vector2(0, 0.5),
	Vector2(12, 2), Vector2(9, 0.5), Vector2(5, 0.5), Vector2(7, 2), Vector2(4, 0.5), Vector2(0, 0.5), Vector2(5, 1), Vector2(4, 1), Vector2(2, 1), Vector2(0, 3)]
const BASS: Dictionary[int, int] = {2: -12, 5: -12, 8: -5, 12: -12, 15: -10, 19: -5, 22: -5, 26: -12, 29: -7, 32: -12, 35: -7, 38: -12, 41: -7, 44: -12, 47: -5, 50: -12}
const BEAT := 0.62
const DROP := 1.5

var rounds := 0 ## Left to play.

var _arms: Node3D
var _hung: Array[Node3D] = []
var _note := 0
var _wait := 0.0
var _turning := 0.0
var _slower := 1.0


func _ready() -> void:
	var brass := "#b58a3e r0.32 m0.85"
	tube([Vector3.ZERO, Vector3(0, -DROP + 0.05, 0)], 0.003, brass)
	cylinder(0.05, 0.012, Vector3(0, -0.006, 0), "#ece9de r0.22")
	_arms = pivot(Vector3(0, -DROP, 0))
	lathe([Vector2(0, -0.012), Vector2(0.03, -0.01), Vector2(0.058, 0.0), Vector2(0.06, 0.035), Vector2(0.05, 0.048), Vector2(0.012, 0.06), Vector2(0, 0.06)], Vector3.ZERO, "#17307f r0.22", _arms)
	for i: int in 6:
		var angle := TAU * i / 6.0
		var tip := Vector3(cos(angle), 0, sin(angle)) * 0.3
		tube([Vector3(0, 0.03, 0), tip * 0.55 + Vector3(0, 0.055, 0), tip], 0.003, brass, _arms)
		var low := -0.15 if i % 2 == 0 else -0.09
		tube([tip, tip + Vector3(0, low, 0)], 0.0008, "#d8d0c0 r0.8", _arms)
		var one := pivot(tip + Vector3(0, low - 0.04, 0), _arms)
		if i % 2 == 0:
			model("knits", one, ["whale"])["whale"].transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3(0, -0.04, 0))
		else:
			var star := PackedVector2Array()
			for k: int in 10:
				star.append(Vector2.from_angle(PI / 2.0 + k * PI / 5.0) * (0.055 if k % 2 == 0 else 0.026))
			part(Shapes.prism(star, 0.012, Blocks.material("#e6b84a r0.5")), Vector3.ZERO, one)
		_hung.append(one)
	handle("Wind the lullaby", Vector3(0.66, 0.34, 0.66), Vector3(0, -DROP - 0.06, 0), func(_by: Player) -> void: wind())
	set_process(false)


func wind() -> void:
	sound(P + "ratchet", Vector3(0, -DROP, 0), -8.0, 1.3)
	rounds = 2
	_note = 0
	_wait = 0.9
	_slower = 1.0
	set_process(true)


func _process(delta: float) -> void:
	_turning = move_toward(_turning, 1.0 if rounds > 0 else 0.0, delta * 0.4)
	_arms.rotation.y += delta * 0.55 * _turning / _slower
	for i: int in _hung.size():
		_hung[i].rotation.y -= delta * (0.35 + 0.1 * i) * _turning
	if rounds <= 0:
		if _turning <= 0.0:
			set_process(false)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var note := TUNE[_note]
	if away() < 16.0:
		sound(P + "tine", Vector3(0, -DROP, 0), -6.0, pow(2.0, note.x / 12.0))
		if BASS.has(_note):
			sound(P + "tine", Vector3(0, -DROP, 0), -11.0, pow(2.0, float(BASS[_note]) / 12.0))
	_wait = note.y * BEAT * _slower
	_note += 1
	if _note >= TUNE.size():
		_note = 0
		rounds -= 1
		_slower += 0.22
		_wait += 0.6
