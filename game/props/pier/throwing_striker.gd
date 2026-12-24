class_name PierThrowingStriker
extends PierThrowingGame
## The high striker. Lift the mallet, watch the lamps climb the tower and fall again, and swing
## when they are at the top. The puck runs up its wire as far as the lamps were.

const RANKS: Array[String] = ["Seasick", "Landlubber", "Passenger", "Deckhand", "Bosun", "First Mate", "Captain", "Admiral"]
const TICKETS: Array[int] = [1, 1, 2, 2, 3, 4, 6, 8]
const TOWER_Z := -1.48
const LOW := 0.72 # Where the painted ranks begin, and how tall they are together.
const TALL := 6.2
const BELL_AT := 7.29
const FULL := 0.95 # As much as this rings the bell.
const LIFT := 0.45 # Seconds to raise the mallet.
const SHOULDER := Vector3(0, 1.25, 0.25)
const OVERHEAD := Vector3(0, 1.5, 0.85) # Where it goes when raised, out of the way of the eyes.
const REACH := 1.41
const DOWN := 0.755 # Angles of the mallet: on the pad, held ready, and overhead.
const HELD := 1.15
const RAISED := 3.35
const LEANING := Vector3(0.62, 1.58, -0.33)

enum {READY, LIFTED, SWINGING, RISING}

var rank := -1
var bells := 0
var in_a_row := 0

var _state := READY
var _held := 0.0
var _power := 0.0
var _swing := 0.0
var _height := 0.0 # Of the puck above its rest, and its speed.
var _speed := 0.0
var _has_paid := true
var _watch := 3.2 # The height the player looks at.
var _angle := HELD
var _lamps: ShaderMaterial
var _puck: MeshInstance3D
var _mallet: Node3D
var _gloves: Node3D


func _ready() -> void:
	set_up("striker", "Lift the mallet", "Hold [Space] or click  Lift the mallet      Let go  Swing, when the lamps are at the top      [Esc]  Stop",
			Vector3(1.3, 1.3, 0.3), Vector3(0, 1.0, -0.1), Vector3(0, 1.66, 0.45), Vector3(0, 3.2, TOWER_Z), 78.0)
	_lean_most = 0.0
	_aim_most = Vector2(0.5, 0.5)
	var panel := MeshInstance3D.new()
	panel.mesh = PierThrowingMesh.new().whole(Vector2(0.83, TALL), Transform3D(Basis.IDENTITY, Vector3(0, LOW + TALL / 2.0, TOWER_Z + 0.02))).painted(PierThrowingMesh.sheet("ranks"))
	panel.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(panel)
	var boards := PierThrowingMesh.new()
	boards.picture("striker", Vector2(1.17, 0.388), Transform3D(Basis.IDENTITY, Vector3(-1.38, 1.97, -0.242)))
	boards.picture("slate", Vector2(0.38, 0.17), Transform3D(Basis.from_euler(Vector3(0, 0, 0.05)), Vector3(-1.38, 1.56, -0.255)))
	part(boards.painted(PierThrowingMesh.sheet()), Vector3.ZERO)
	slate(Vector3(-1.28, 1.565, -0.248), Vector3(0, 0, 3))
	_slate.pixel_size = 0.055 / 64.0
	_build_lamps()
	var made := PierThrowingMesh.new()
	made.rod(0.07, 0.1, "#7d2f25", Vector3.ZERO, Vector3.ZERO, 18).rod(0.074, 0.018, "#a8874a", Vector3(0, 0.05, 0), Vector3.ZERO, 18).rod(0.074, 0.018, "#a8874a", Vector3(0, -0.05, 0), Vector3.ZERO, 18).rod(0.02, 0.035, "#3a3a3a", Vector3(0, 0.075, 0), Vector3.ZERO, 10)
	_puck = part(made.done(0.5, 0.3), Vector3(0, LOW, TOWER_Z + 0.09))
	_puck.visibility_range_end = 40.0
	_build_mallet()
	_put_down()
	lamp(Vector3(0, 2.9, 0.35), Color("ffc58a"), 0.8, 4.5)
	lamp(Vector3(0, 6.9, -0.6), Color("ffc58a"), 0.7, 3.2)


func capture() -> Variant:
	return {"best": best, "bells": bells}


func restore(state: Variant) -> void:
	super(state)
	bells = int((state as Dictionary).get("bells", 0))


func _show_best() -> void:
	_slate.text = "-" if best == 0 else ("Bell" if best > RANKS.size() else RANKS[best - 1])


func _say_best() -> void:
	post.say_hint(_hint + ("" if best == 0 else "      Best  " + _slate.text))


## How far up the lamps are after the mallet has been overhead this long. They hurry as arms tire.
static func lamps_after(seconds: float) -> float:
	if seconds <= 0.0:
		return 0.0
	return 0.5 - 0.5 * cos(TAU * seconds * (0.62 + 0.035 * minf(seconds, 9.0)))


func _start() -> void:
	_gloves.show()
	_watch = 3.2
	_angle = HELD


func _stop() -> void:
	if _state == LIFTED:
		_state = READY
		_show_lamps(0.0)
	if _state != SWINGING:
		_put_down()


func _press() -> void:
	if _state == READY:
		_state = LIFTED
		_held = 0.0
		sound("pier_creak_2", Vector3(0, 1.2, 0), -18.0, 1.2)


func _let_go() -> void:
	if _state == LIFTED:
		swing(maxf(lamps_after(_held - LIFT), 0.06 * _held / LIFT))


## Brings the mallet down this hard, from 0 to 1.
func swing(power: float) -> void:
	_state = SWINGING
	_power = clampf(power, 0.02, 1.0)
	_swing = 0.0
	_has_paid = false
	set_process(true)
	sound("pier_throwing_whoosh", Vector3(0, 1.5, 0), -4.0, 0.7)


func _is_busy() -> bool:
	return _state != READY


func _tick(delta: float) -> void:
	var want := 3.2
	match _state:
		LIFTED:
			_held += delta
			_angle = lerpf(HELD, RAISED, smoothstep(0.0, LIFT, _held)) + sin(_time * 31.0) * 0.008 * minf(_held, 4.0)
			_show_lamps(lamps_after(_held - LIFT))
		SWINGING:
			want = 0.75
			_swing += delta / 0.19
			_angle = lerpf(RAISED if _held > LIFT else _angle, DOWN, clampf(_swing * _swing, 0.0, 1.0))
			if _swing >= 1.0:
				_strike()
		RISING:
			want = maxf(LOW + _height, 2.2) if _speed > 0.0 or _height > 0.9 else 3.2
			_move_puck(delta)
			if _speed < 0.0:
				_angle = lerpf(_angle, HELD, 1.0 - exp(-5.0 * delta))
		READY:
			_angle = lerpf(_angle, HELD, 1.0 - exp(-7.0 * delta))
	if post.in_use():
		_watch = lerpf(_watch, want, 1.0 - exp(-(11.0 if _state == SWINGING else 7.5) * delta))
		_look.x = atan2(_watch - _eye.y, _eye.z - TOWER_Z)
		_mallet.position = SHOULDER.lerp(OVERHEAD, smoothstep(HELD, RAISED, _angle))
		_mallet.rotation = Vector3(_angle, 0, 0)


func _strike() -> void:
	_state = RISING
	sound("pier_throwing_mallet", Vector3(0, 0.2, -0.72), lerpf(-9.0, 2.0, _power), lerpf(1.2, 0.95, _power))
	sound("pier_throwing_puck", Vector3(0, 1.6, TOWER_Z), lerpf(-14.0, -3.0, _power), lerpf(1.4, 1.0, _power))
	if not post.in_use():
		_put_down()
	rank = RANKS.size() if _power >= FULL else clampi(int(_power * RANKS.size()), 0, RANKS.size() - 1)
	_height = 0.0
	_speed = sqrt(2.0 * FALL * (BELL_AT - LOW + 0.5 if _power >= FULL else _power * TALL))
	Pier.punch(self, "striker")


func _move_puck(delta: float) -> void:
	_speed -= FALL * delta
	_height += _speed * delta
	if LOW + _height >= BELL_AT and _speed > 0.0:
		_height = BELL_AT - LOW
		_speed = -0.6
		sound("pier_throwing_gong", Vector3(0, BELL_AT, TOWER_Z), 6.0)
		_lamps.set_shader_parameter(&"idle", 1.0)
	if _speed <= 0.0 and not _has_paid:
		_has_paid = true
		_pay()
	if _height <= 0.0 and _speed < 0.0:
		_height = 0.0
		if _speed < -1.2:
			sound("pier_throwing_land", Vector3(0, LOW, TOWER_Z), clampf(-16.0 - _speed * 1.2, -14.0, -2.0))
			_speed *= -0.18
		else:
			_state = READY
			_show_lamps(0.0)
	_puck.position.y = LOW + _height


func _pay() -> void:
	var rang := rank == RANKS.size()
	in_a_row = in_a_row + 1 if rang else 0
	bells += int(rang)
	finish(rank + 1, 10 + (5 if in_a_row >= 3 else 0) if rang else TICKETS[rank])


func _show_lamps(level: float) -> void:
	_lamps.set_shader_parameter(&"level", level)
	_lamps.set_shader_parameter(&"idle", 1.0 if _state == READY else 0.0)


func _put_down() -> void:
	_gloves.hide()
	_mallet.position = LEANING
	_mallet.rotation = Vector3(-0.09, 0, 0.02)


# Building

func _build_lamps() -> void:
	_lamps = ShaderMaterial.new()
	_lamps.shader = preload("res://game/props/pier/throwing_bulbs.gdshader")
	var bulb := SphereMesh.new()
	bulb.radius = 0.024
	bulb.height = 0.048
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = _lamps
	const EACH := 50
	var lamps := MultiMeshInstance3D.new()
	lamps.multimesh = MultiMesh.new()
	lamps.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lamps.multimesh.use_custom_data = true
	lamps.multimesh.mesh = bulb
	lamps.multimesh.instance_count = EACH * 2
	for i: int in EACH * 2:
		var up := float(i % EACH) / (EACH - 1)
		lamps.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-0.46 if i < EACH else 0.46, LOW + 0.05 + up * (TALL + 0.1), TOWER_Z + 0.055)))
		# Most of the topmost ones went long ago, so the last bit has to be guessed.
		var dead := (i * 7) % 11 in [2, 5] or (up > 0.9 and i % 3 != 0)
		lamps.multimesh.set_instance_custom_data(i, Color(up * 0.99 + 0.005, 0.0 if dead else 1.0, 0, 0))
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(lamps)
	_show_lamps(0.0)


## Hangs down from the player's shoulder, so that turning it swings it.
func _build_mallet() -> void:
	_mallet = pivot(LEANING)
	var made := PierThrowingMesh.new()
	made.add(Shapes.tube(PackedVector3Array([Vector3(0, -0.47, 0), Vector3(0.002, -0.9, 0.003), Vector3(0, -REACH, 0)]), 0.0165, null, 10), "#8a6b45")
	made.rod(0.019, 0.16, "#3b3531", Vector3(0, -0.57, 0), Vector3.ZERO, 10) # Tape
	made.rod(0.068, 0.2, "#7a5a3a", Vector3(0, -REACH, 0), Vector3(90, 0, 0), 20)
	for side: float in [-1.0, 1.0]:
		made.rod(0.071, 0.022, "#3a3a3a", Vector3(0, -REACH, side * 0.078), Vector3(90, 0, 0), 20)
		made.rod(0.066, 0.02, "#241f1c", Vector3(0, -REACH, side * 0.108), Vector3(90, 0, 0), 20)
	part(made.done(0.8), Vector3.ZERO, _mallet)
	_gloves = pivot(Vector3.ZERO, _mallet)
	var grip := glove()
	for i: int in 2:
		var hand := part(grip, Vector3([0.045, -0.045][i] as float, -0.54 - i * 0.13, 0.0), _gloves)
		hand.rotation_degrees = Vector3(-90, 0, [90, -90][i] as float)
