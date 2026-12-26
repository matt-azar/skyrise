class_name VaultMarbleRun
extends Prop
## A marble run that the children made from ration tins. Each chute tilts on its nail,
## and a marble falls, rolls and jumps from one to the next toward the jars.
##
## The marble moves in the plane of the board, in steps short enough to always go the
## same way for the same tilts.

const MARBLE := 0.014
const HALF := 0.2 ## Of a chute.
const SIDE := 0.8 ## From the middle of the board to its edge.
const DEPTH := 0.085 ## From the wall to the middle of a marble.
const CHUTES: Array[Vector2] = [Vector2(-0.38, 1.62), Vector2(0.30, 1.50), Vector2(-0.16, 1.27), Vector2(0.44, 1.16), Vector2(-0.50, 1.02), Vector2(0.10, 0.92)]
const JARS: Array[float] = [-0.6, -0.3, 0.0, 0.3, 0.6]
const MOUTH := 0.055 ## Half of a jar's.
const LIP := 0.62 ## How high the jars reach.
const START := Vector2(-0.5, 1.9)
const STEEPEST := 0.7
const STEP := 1.0 / 240.0
const COLORS: Array[String] = ["#2f6fae r0.08 m0.1", "#b8322a r0.08 m0.1", "#e0a92a r0.08 m0.1", "#3b8a55 r0.08 m0.1", "#7a4fa0 r0.08 m0.1"]
## The paint that is left on each tin.
const TINS: Array[String] = ["#8f2a22 r0.45 m0.3", "#6d7350 r0.5 m0.3", "#c79a2e r0.45 m0.3", "#2f5a78 r0.45 m0.3", "#d3cbb2 r0.5 m0.2", "#3f6a4c r0.45 m0.3"]

var tilts: Array[float] = [-0.26, 0.26, -0.26, 0.26, -0.26, 0.26]
var filled: Array[bool] = [false, false, false, false, false]
var used := 0
var best := 0
var chosen := 0

var _station: PropStation
var _chutes: Array[Node3D] = []
var _kept: Array[MeshInstance3D] = []
var _marble: MeshInstance3D
var _peg: MeshInstance3D
var _card: Label3D
var _roll: AudioStreamPlayer3D
var _creak: AudioStreamPlayer3D
var _at := Vector2.ZERO
var _speed := Vector2.ZERO
var _is_rolling := false
var _touching := false
var _over := 0.0
var _slow := 0.0


func _ready() -> void:
	remember()
	for i: int in CHUTES.size():
		var chute := pivot(Vector3(CHUTES[i].x, CHUTES[i].y, 0.05))
		_build_chute(chute, TINS[i])
		BarMesh.merge(chute)
		_chutes.append(chute)
	for i: int in JARS.size():
		_kept.append(ball(MARBLE, Vector3(JARS[i], 0.506 + MARBLE, DEPTH), COLORS[i]))
	_marble = ball(MARBLE, Vector3.ZERO, COLORS[0])
	_peg = lathe([Vector2(0, -0.012), Vector2(0.016, -0.012), Vector2(0.018, 0), Vector2(0.012, 0.012), Vector2(0, 0.014)], Vector3.ZERO, "#e2b834 r0.4 g0.7")
	_peg.rotation.x = PI / 2.0
	_card = words("", 0.046, Vector3(0.585, 1.92, 0.034), Color("2a2f2a"), "hand")
	_roll = loop("loop_haunted_nursery_marble", Vector3(0, 1.2, 0.1), -40.0, 9.0)
	_station = station("Play with the marble run", "[A] [D]  Choose a chute      [W] [S]  Tilt it      [Space]  Drop a marble      [Esc]  Leave", Vector3(1.7, 1.5, 0.2), Vector3(0, 1.22, 0.06), Vector3(0, 1.34, 1.56), Vector3(0, 1.27, 0))
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		set_physics_process(true)
		_show())
	_station.finished.connect(_show)
	var bulb := ball(0.022, Vector3(0, 2.13, 0.345), "#ffe2b0 r0.4 g2.2")
	var light := lamp(Vector3(0, 2.06, 0.4), Color("ffdcaa"), 0.9, 2.6)
	light.distance_fade_begin = 12.0
	var shine := func(on: bool) -> void:
		light.visible = on
		bulb.visible = on
	Basement.of(self).power_changed.connect(shine)
	shine.call(Basement.of(self).power())
	Blocks.light_from_probes(self)
	_show()
	set_physics_process(false)


func capture() -> Variant:
	return {"tilts": tilts, "filled": filled, "used": used, "best": best}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	tilts.assign((kept.tilts as Array).map(func(value: Variant) -> float: return float(value)))
	filled.assign((kept.filled as Array).map(func(value: Variant) -> bool: return bool(value)))
	used = int(kept.used)
	best = int(kept.best)
	_is_rolling = false
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		drop()
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		chosen = posmod(chosen + (1 if event.is_action_pressed(&"right") else -1), CHUTES.size())
		sound("vault_tick", _chutes[chosen].position, -18.0, 1.3)
		_show()


## Lets a marble go from the tin at the top. After all jars are full it empties them first.
func drop() -> void:
	if _is_rolling:
		return
	if not filled.has(false):
		filled.assign([false, false, false, false, false])
		used = 0
	used += 1
	_at = START
	_speed = Vector2.ZERO
	_is_rolling = true
	_over = 0.0
	_slow = 0.0
	sound("vault_marble_tap", _where(), -10.0, 1.2)
	_marble.mesh = _kept[filled.find(false)].mesh
	_show()
	set_physics_process(true)


func is_rolling() -> bool:
	return _is_rolling


func _physics_process(delta: float) -> void:
	var tilt := -_station.stick().y
	if absf(tilt) > 0.1:
		tilts[chosen] = clampf(tilts[chosen] + tilt * 0.55 * delta, -STEEPEST, STEEPEST)
		_place()
	_over += delta
	while _over > STEP and _is_rolling:
		_over -= STEP
		_step()
	var loud := clampf(_speed.length() / 1.6, 0.0, 1.0) if _is_rolling and _touching else 0.0
	if (loud > 0.02) != _roll.playing:
		_roll.playing = loud > 0.02
	_roll.volume_db = linear_to_db(maxf(loud, 0.01)) - 6.0
	_roll.pitch_scale = 0.8 + loud * 0.7
	if _is_rolling:
		_marble.position = _where()
		_roll.position = _marble.position
		_slow = _slow + delta if _speed.length() < 0.02 else 0.0
		if _slow > 6.0 or (_slow > 1.0 and not _station.in_use()): # Left lying on a level chute.
			_finish(-1)
	elif not _station.in_use():
		set_physics_process(false)


func _step() -> void:
	_speed.y -= 9.8 * STEP
	_at += _speed * STEP
	_touching = false
	if absf(_at.x) > SIDE - MARBLE:
		_at.x = signf(_at.x) * (SIDE - MARBLE)
		_speed.x *= -0.4
		_tap(absf(_speed.x), 0.8)
	for i: int in CHUTES.size():
		var along := Vector2.from_angle(tilts[i])
		var spot := CHUTES[i] + along * clampf((_at - CHUTES[i]).dot(along), -HALF, HALF)
		var away := _at - spot
		var far := away.length()
		if far >= MARBLE or far == 0.0:
			continue
		away /= far
		_at += away * (MARBLE - far)
		_touching = true
		var into := _speed.dot(away)
		if into < 0.0:
			_speed -= away * into * (1.35 if into < -0.25 else 1.0)
			_tap(-into, 1.0 + 0.05 * i)
		_speed *= exp(-0.35 * STEP)
	if _at.y < LIP:
		for i: int in JARS.size():
			if absf(_at.x - JARS[i]) < MOUTH:
				_finish(i)
				return
		_finish(-1)


func _tap(hard: float, pitch: float) -> void:
	if hard > 0.25:
		sound("vault_marble_tap", _where(), lerpf(-20.0, -4.0, clampf(hard / 2.5, 0.0, 1.0)), pitch * randf_range(0.97, 1.03))


## The marble has come to rest in a jar, or beside them all.
func _finish(jar: int) -> void:
	_is_rolling = false
	if jar < 0:
		sound("vault_marble_floor", Vector3(_at.x, 0.45, DEPTH), -8.0)
	else:
		sound("vault_marble_jar", Vector3(JARS[jar], 0.55, DEPTH), -4.0, 0.94 + jar * 0.05)
		filled[jar] = true
		fact("vault_marble_jar")
		if not filled.has(false):
			best = used if best == 0 else mini(best, used)
			Captions.say(self, "Every jar has a marble. It took %d marbles." % used)
			fact("vault_marble_run")
	_show()


func _where() -> Vector3:
	return Vector3(_at.x, _at.y, DEPTH)


func _show() -> void:
	for i: int in JARS.size():
		_kept[i].visible = filled[i]
	_marble.visible = _is_rolling
	_card.text = "Marbles  %d\nFewest  %s" % [used, str(best) if best > 0 else "-"]
	_peg.visible = _station.in_use()
	_place()


func _place() -> void:
	for i: int in _chutes.size():
		_chutes[i].rotation.z = tilts[i]
	_peg.position = Vector3(CHUTES[chosen].x, CHUTES[chosen].y - 0.012, 0.115)


## A strip of tin bent into a channel. The marble rolls along the origin's X axis.
func _build_chute(chute: Node3D, paint: String) -> void:
	var tin := "#a9aea2 r0.35 m0.7"
	box(Vector3(HALF * 2.0, 0.0016, 0.05), Vector3(0, -0.0009, 0.035), tin, chute)
	box(Vector3(HALF * 2.0, 0.03, 0.0016), Vector3(0, 0.014, 0.0105), paint, chute)
	box(Vector3(HALF * 2.0, 0.01, 0.0016), Vector3(0, 0.004, 0.0595), paint, chute)
	tube([Vector3(-HALF, 0.009, 0.0595), Vector3(HALF, 0.009, 0.0595)], 0.0018, tin, chute)
	cylinder(0.0035, 0.07, Vector3(0, -0.006, 0.03), "#57514b r0.4 m0.8", chute).rotation.x = PI / 2.0
	cylinder(0.009, 0.003, Vector3(0, -0.006, 0.066), "#57514b r0.4 m0.8", chute).rotation.x = PI / 2.0
