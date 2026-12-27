class_name RomeTiberChariot
extends Prop
## Caesar's chariot, up on blocks, with a practice team. The wheels turn, the course goes by
## under them as far as anyone can tell, and seven gilt eggs count the laps.

const LAPS := 7
const LAP := 34.0 # Meters
const WHEEL := 0.46
const HINT := "[Space]  Flick the reins each time the horses' heads drop      [Esc]  Step down"
const NODS := 1.15 # Of the horses' heads, in radians for each meter.
const GOOD := 0.6 # What a flick has to be worth to count as well timed.

@export var eggs_at := Vector3(2.0, 0, -3.4)

var stand: PropStation
var speed := 0.0
var distance := 0.0
## The quickest seven laps, in seconds. 0 until there is one.
var best := 0.0

var _wheels: Array[Node3D] = []
var _eggs: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _reins: Array[Node3D] = []
var _rumble: AudioStreamPlayer3D
var _clock := 0.0
var _since := 9.0
var _since_snort := 9.0
var _snap := 0.0
var _down := 0
var _finished := false
var _told := ""
var _beat := 0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		_wheels.append(_wheel(Vector3(side * 0.74, 0.62, 0.0)))
		var head := pivot(Vector3(side * 0.42, 1.18, -2.25))
		var horse := (load("res://art/models/horse_head/horse_head.gltf") as PackedScene).instantiate() as Node3D
		horse.scale = Vector3.ONE * 1.6
		horse.rotation.y = PI
		head.add_child(horse)
		Blocks.light_from_probes(horse)
		_heads.append(head)
		var strap := pivot(Vector3(side * 0.13, 1.28, -0.42))
		var ways: Array[Vector3] = []
		for i: int in 9:
			var t := i / 8.0
			ways.append(Vector3(side * 0.24 * t, 0.12 * t - 0.16 * sin(t * PI), -1.72 * t))
		tube(ways, 0.007, "#3b1d12 r0.8", strap)
		_reins.append(strap)
	for i: int in LAPS:
		var egg := ball(0.055, eggs_at + Vector3(-0.54 + 0.18 * i, 1.72, 0), "#b8923f r0.3 m0.9")
		egg.scale.y = 1.3
		_eggs.append(egg)
	stand = station("Take the reins", HINT, Vector3(1.0, 1.0, 0.3), Vector3(0, 0.95, 0.62), Vector3(0, 2.02, 0.18), Vector3(0.12, 1.45, -2.4))
	stand.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			if _finished and speed < 3.0:
				_begin()
			elif not _finished:
				flick())
	stand.began.connect(_begin)
	_rumble = loop("loop_rome_tiber_wheels", Vector3(0, 0.6, 0), -60.0)
	set_process(false)
	remember()


func _wheel(at: Vector3) -> Node3D:
	var made := pivot(at)
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(0, cos(TAU * i / 32.0), sin(TAU * i / 32.0)) * WHEEL)
	tube(rim, 0.034, "#5a3a22 r0.7", made)
	var tire := part(Shapes.lathe(PackedVector2Array([Vector2(WHEEL + 0.026, -0.03), Vector2(WHEEL + 0.045, -0.03), Vector2(WHEEL + 0.045, 0.03), Vector2(WHEEL + 0.026, 0.03)]), Blocks.material("#7a5a30 r0.42 m0.85"), 32), Vector3.ZERO, made)
	tire.rotation.z = PI / 2.0
	var hub := cylinder(0.075, 0.20, Vector3.ZERO, "#b8923f r0.35 m0.9", made)
	hub.rotation.z = PI / 2.0
	for i: int in 8:
		var spoke := pivot(Vector3.ZERO, made)
		spoke.rotation.x = TAU * i / 8.0
		lathe([Vector2(0.024, 0.05), Vector2(0.017, 0.16), Vector2(0.026, 0.24), Vector2(0.017, 0.32), Vector2(0.024, WHEEL)], Vector3.ZERO, "#7c1f1f r0.6", spoke)
	return made


func _begin() -> void:
	speed = 0.0
	distance = 0.0
	_clock = 0.0
	_down = 0
	_finished = false
	_since = 9.0
	_told = ""
	_beat = 0
	for egg: Node3D in _eggs:
		egg.position.y = eggs_at.y + 1.72
	stand.say_hint(HINT)
	_rumble.play()
	set_process(true)


## A flick as the heads drop is worth most, and more so the faster the team goes. A flurry
## of them only annoys it.
func flick() -> void:
	var worth := timing()
	speed = clampf(speed + lerpf(2.6, 1.45, _pace()) * worth - (0.5 if _since < 0.15 else 0.0), 0.0, 15.0)
	_since = 0.0
	if worth >= GOOD:
		_snap = 1.0
		sound("rome_tiber_reins", Vector3(0, 1.2, -0.8), -3.0, randf_range(1.0, 1.1))
	else:
		_snap = 0.3
		sound("rome_tiber_reins", Vector3(0, 1.2, -0.8), -13.0, 0.75)
		if _since_snort > 1.5 and speed > 3.0:
			_since_snort = 0.0
			sound("rome_camp_snort", Vector3(0, 1.3, -2.2), -8.0)


## What a flick would be worth now, from 0 to 1. At a walk the moment hardly matters.
func timing() -> float:
	var on_beat := smoothstep(-0.25, 0.75, -sin(distance * NODS))
	return smoothstep(0.1, 0.3, _since) * lerpf(1.0, on_beat, _pace())


func _pace() -> float:
	return clampf(speed / 9.0, 0.0, 1.0)


func laps() -> int:
	return mini(int(distance / LAP), LAPS)


func _process(delta: float) -> void:
	_since += delta
	_since_snort += delta
	speed = move_toward(speed * exp(-0.16 * delta), 0.0, delta * (0.5 if stand.in_use() and not _finished else 4.0))
	_snap = move_toward(_snap, 0.0, delta * 3.0)
	if distance > 0.0 or speed > 0.0:
		_clock += delta
	distance += speed * delta
	for wheel: Node3D in _wheels:
		wheel.rotate_x(-speed * delta / WHEEL)
	var stride := distance * NODS
	var pace := _pace()
	for i: int in _heads.size():
		# Both drop together, because the player times the reins by them.
		_heads[i].rotation.x = sin(stride + i * 0.25) * (0.05 + 0.13 * pace) * minf(speed, 1.0) - _snap * 0.06
		_heads[i].position.y = 1.18 + sin(stride + i * 0.25) * 0.035 * pace
	for strap: Node3D in _reins:
		strap.scale.y = 1.0 + _snap * 1.3 * sin(_since * 26.0)
	_rumble.volume_db = lerpf(-34.0, 0.0, clampf(speed / 7.0, 0.0, 1.0))
	_rumble.pitch_scale = clampf(0.55 + speed * 0.09, 0.5, 1.9)
	var beat := floori((stride + PI / 2.0) / TAU) # A fore hoof lands as the heads are lowest.
	if beat != _beat and speed > 0.5:
		_beat = beat
		sound("haunted_trade_hoof", Vector3(0, 0.3, -2.2), -5.0, randf_range(0.92, 1.05))
	if stand.in_use():
		var shake := Vector3(sin(stride * 2.3), sin(stride * 3.1 + 1.0), 0) * 0.010 * pace
		stand.view.position = Vector3(0, 2.02, 0.18) - stand.position + shake
		stand.view.rotation.z = sin(stride * 0.5) * 0.02 * pace
		_count()
	elif speed <= 0.0:
		_rumble.stop()
		set_process(false)


func _count() -> void:
	if _finished:
		return
	_show_laps()
	while _down < laps():
		var egg := _eggs[_down]
		create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(egg, ^"position:y", eggs_at.y + 1.25, 0.6)
		sound("rome_tiber_peg", egg.position, 2.0, 0.8)
		_down += 1
		if _down == LAPS - 1:
			sound("rome_tiber_shout_1", eggs_at + Vector3(0, 1.5, 0), -8.0)
			Captions.say(self, "The last lap.", 1.6)
	if _down < LAPS:
		return
	_finished = true
	sound("rome_tiber_shout_2", eggs_at + Vector3(0, 1.5, 0), -3.0)
	var record := best <= 0.0 or _clock < best
	if record:
		best = _clock
	Captions.say(self, "You finished seven laps in %d seconds%s." % [roundi(_clock), ", your best" if record else ""], 5.0)
	stand.say_hint("[Space]  Race again      [Esc]  Step down")
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"race", {"seconds": _clock})


## The lap and the seconds, once the first ones are over and the keys have been read.
func _show_laps() -> void:
	if distance < 12.0:
		return
	var text := "Lap %d of %d      %d seconds" % [mini(laps() + 1, LAPS), LAPS, int(_clock)]
	if best > 0.0:
		text += "      Best: %d" % roundi(best)
	if text != _told:
		_told = text
		stand.say_hint(text)


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = float(state.get("best", best))
