class_name HauntedMobile
extends HauntedNursery
## A music box mobile over a small bed: a moth, a lily, a moon, a star and a
## house. Wind it, and it plays "Lavender's Blue" slower and slower. The origin
## is the hook.

const TUNE: Array[Array] = [[0, 2], [7, 1], [7, 1], [7, 2], [5, 1], [4, 1], [2, 2], [0, 2], [0, 2], [9, 1], [9, 1], [9, 4],
	[0, 2], [7, 1], [7, 1], [7, 2], [5, 1], [4, 1], [2, 2], [0, 2], [5, 2], [4, 2], [2, 2], [0, 4]]
const BEAT := 0.27
const DROP := 0.42

var spring := 0.0

var _arms: Node3D
var _hung: Array[Node3D] = []
var _note := 0
var _wait := 0.0


func _ready() -> void:
	tube([Vector3(0, 0.0, 0), Vector3(0, -DROP + 0.04, 0)], 0.002, "haunted_brass")
	_arms = pivot(Vector3(0, -DROP, 0))
	lathe([Vector2(0, 0), Vector2(0.05, 0.004), Vector2(0.056, 0.02), Vector2(0.05, 0.045), Vector2(0.012, 0.06), Vector2(0, 0.06)], Vector3.ZERO, "haunted_brass", _arms)
	var shapes: Array = [HauntedToyTheater.moth(0.075), _lily(), _moon(), _star(), _house()]
	var paints: Array[String] = ["#b8a484 r0.6", "#e4dcc8 r0.6", "#d8b860 r0.4 m0.5", "#a8b4bc r0.4 m0.5", "#7a2c34 r0.6"]
	for i: int in 5:
		var angle := TAU * i / 5.0
		var tip := Vector3(cos(angle), 0, sin(angle)) * 0.27
		tube([Vector3(0, 0.03, 0), tip * 0.6 + Vector3(0, 0.05, 0), tip], 0.0025, "haunted_brass", _arms)
		tube([tip, tip + Vector3(0, -0.12 - 0.03 * (i % 2), 0)], 0.0007, "#d8d0c0 r0.8", _arms)
		var one := pivot(tip + Vector3(0, -0.18 - 0.03 * (i % 2), 0), _arms)
		part(HauntedShapes.prism(shapes[i], 0.006, Blocks.material(paints[i])), Vector3.ZERO, one)
		_hung.append(one)
	handle("Wind the music box", Vector3(0.62, 0.5, 0.62), Vector3(0, -DROP - 0.08, 0), func(_by: Player) -> void: wind())
	set_process(false)


func wind() -> void:
	sound("hotel_crank", Vector3(0, -DROP, 0), -12.0, 1.7)
	spring = 1.0
	_note = 0
	_wait = 0.7
	set_process(true)


func _process(delta: float) -> void:
	spring = maxf(spring - delta / 40.0, 0.0)
	var haste := clampf(spring * 2.4, 0.12, 1.0)
	_arms.rotation.y += delta * 0.9 * haste
	for i: int in _hung.size():
		_hung[i].rotation.y += delta * (0.5 + 0.17 * i) * haste
	_wait -= delta * haste
	if _wait > 0.0:
		return
	if spring <= 0.02 and _note % TUNE.size() == TUNE.size() - 1: # One note short.
		set_process(false)
		return
	var note: Array = TUNE[_note % TUNE.size()]
	_note += 1
	_wait = BEAT * float(note[1])
	if away() < 14.0:
		sound(N + "tine", Vector3(0, -DROP, 0), -12.0, pow(2.0, (float(note[0]) - 5.0) / 12.0))


static func _star() -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in 10:
		made.append(Vector2.from_angle(PI / 2.0 + i * PI / 5.0) * (0.052 if i % 2 == 0 else 0.022))
	return made


static func _moon() -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in 13:
		made.append(Vector2.from_angle(lerpf(-1.9, 1.9, i / 12.0) + PI) * 0.055)
	for i: int in 11:
		made.append(Vector2(0.026, 0) + Vector2.from_angle(lerpf(2.2, -2.2, i / 10.0) + PI) * 0.045)
	return made


static func _lily() -> PackedVector2Array:
	var made := PackedVector2Array([Vector2(-0.003, -0.07), Vector2(0.004, -0.07), Vector2(0.006, -0.02), Vector2(0.03, 0.012), Vector2(0.056, 0.045), Vector2(0.028, 0.036), Vector2(0.022, 0.06), Vector2(0, 0.034), Vector2(-0.022, 0.06), Vector2(-0.028, 0.036), Vector2(-0.056, 0.045), Vector2(-0.03, 0.012), Vector2(-0.006, -0.02)])
	return made


static func _house() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-0.04, -0.045), Vector2(0.04, -0.045), Vector2(0.04, 0.01), Vector2(0.052, 0.01), Vector2(0, 0.06), Vector2(-0.052, 0.01), Vector2(-0.04, 0.01)])
