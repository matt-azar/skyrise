class_name CasinoBackVault
extends Prop
## The vault's round door. Its lock really works: see CasinoBackLock. A small window over
## the dial shows the wheels, so a patient eye can open it without the numbers. The wall's
## frame is in the data, and +Z faces the count room.

## What Ivy bought in with, what the red bag weighs, and her drawer.
const NUMBERS: Array[int] = [35, 59, 17]
const MIDDLE := Vector3(0, 1.15, 0)
const HINGE := Vector3(-1.4, 1.15, 0.2)
const DIAL := Vector3(-0.42, 1.3, 0.335)
const WHEEL := Vector3(0.42, 1.12, 0.33)
const OPEN := deg_to_rad(-97.0)
const RADIUS := 1.27

var known := false
var is_open := false
var lock := CasinoBackLock.new(NUMBERS)

var _hinge: AnimatableBody3D
var _dial: Node3D
var _wheel: Node3D
var _port: ShaderMaterial
var _station: PropStation
var _swing_handle: Interactable
var _held := 0.0
var _way := 0
var _since := 0.0 # Marks turned since the dial last changed direction
var _against := 0.0
var _tick := 0
var _quiet := 0.0
var _moving := 0


func _ready() -> void:
	remember()
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position = HINGE
	add_child(_hinge)
	Blocks.add_shape(_hinge, "Shape", Vector3(2.3, 2.26, 0.24), -HINGE + MIDDLE + Vector3(0, 0, 0.18))
	var home := -HINGE # Things on the door are placed from the prop's own origin.
	var art := BowlingAssembly.new()
	var steel := "#8f9a9c r0.35 m0.75"
	art.prism(_disc(RADIUS), 0.12, home + Vector3(0, 0, 0.24), steel)
	art.prism(_disc(RADIUS - 0.09), 0.34, home + Vector3(0, 0, 0.1), "#6e7a7d r0.35 m0.75")
	art.prism(_disc(1.02), 0.02, home + Vector3(0, 0, 0.306), "#79868a r0.35 m0.75")
	for i: int in 24:
		var turn := TAU * (i + 0.5) / 24.0
		var at := MIDDLE + Vector3(cos(turn), sin(turn), 0) * 1.15
		if at.y > 0.08:
			art.cylinder(0.03, 0.03, home + at + Vector3(0, 0, 0.31), "#d9a441 r0.35 m0.75", Vector3(90, 0, 0), 10)
	for y: float in [0.62, 1.68]: # Straps of the hinge
		art.rounded(Vector3(0.56, 0.13, 0.05), 0.012, home + Vector3(-1.2, y, 0.32), "#d9a441 r0.35 m0.75")
		art.cylinder(0.075, 0.3, Vector3(0, y - HINGE.y, 0.08), "#d9a441 r0.35 m0.75")
	art.rounded(Vector3(0.44, 0.24, 0.03), 0.01, home + DIAL + Vector3(0, 0.36, -0.01), "#d9a441 r0.35 m0.75")
	art.rounded(Vector3(0.96, 0.17, 0.014), 0.006, home + Vector3(0, 1.985, 0.318), "#d9a441 r0.35 m0.75")
	art.text("HESPER VAULT & LOCK", 0.066, home + Vector3(0, 2.01, 0.3265), "#2a211a r0.35 m0.75", "deco")
	art.text("OF NO FIXED ADDRESS", 0.03, home + Vector3(0, 1.943, 0.3265), "#2a211a r0.35 m0.75", "sign")
	art.cylinder(0.2, 0.02, home + DIAL + Vector3(0, 0, -0.012), "#d9a441 r0.35 m0.75", Vector3(90, 0, 0), 40)
	art.prism(PackedVector2Array([Vector2(-0.014, 0.026), Vector2(0.014, 0.026), Vector2(0, -0.004)]), 0.012, home + DIAL + Vector3(0, 0.168, 0.004), "#c8362c r0.35 m0.75")
	_hinge_part(art.build(), Vector3.ZERO)
	_port = ShaderMaterial.new()
	_port.shader = load("res://game/props/casino/back_port.gdshader") as Shader
	var window := QuadMesh.new()
	window.size = Vector2(0.38, 0.18)
	window.material = _port
	_hinge_part(window, home + DIAL + Vector3(0, 0.36, 0.0055))
	box(Vector3(0.004, 0.19, 0.003), home + DIAL + Vector3(0, 0.36, 0.008), "#ff5a3c g0.8", _hinge)
	_dial = pivot(home + DIAL, _hinge)
	part(_dial_mesh(), Vector3.ZERO, _dial)
	_wheel = pivot(home + WHEEL, _hinge)
	var spokes := BowlingAssembly.new()
	spokes.lathe([Vector2(0.09, -0.03), Vector2(0.085, 0.03), Vector2(0.05, 0.07), Vector2(0, 0.075)], Vector3.ZERO, "#d9a441 r0.35 m0.75", Vector3(90, 0, 0), 20)
	for i: int in 5:
		var way := Vector3(sin(TAU * i / 5.0), cos(TAU * i / 5.0), 0)
		spokes.tube([Vector3(0, 0, 0.05), way * 0.33 + Vector3(0, 0, 0.07)], 0.018, "#c9ccd0 r0.35 m0.75")
		spokes.ball(Vector3.ONE * 0.075, way * 0.34 + Vector3(0, 0, 0.07), "#17130f r0.3")
	part(spokes.build(), Vector3.ZERO, _wheel)
	_station = station("Work the vault's dial", "", Vector3(1.3, 0.95, 0.12), Vector3(-0.02, 1.35, 0.4), Vector3(-0.38, 1.52, 1.24), Vector3(-0.4, 1.475, 0.33))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		set_process(true)
		_tell())
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(_on_pressed)
	_swing_handle = handle("", Vector3(2.2, 2.0, 0.4), home + Vector3(0, 1.2, 0.2), func(_player: Player) -> void: _swing(not is_open), _hinge)
	set_process(false)
	_show()
	_pose(true)


func capture() -> Variant:
	return {"known": known, "open": is_open}


func restore(state: Variant) -> void:
	known = bool(state.get("known", false))
	is_open = bool(state.get("open", false))
	_pose(true)


## Turns the dial by some marks, left if above 0, and says what the works do.
func turn(by: float) -> void:
	if by == 0.0:
		return
	var way := 1 if by > 0.0 else -1
	if way == _way or _way == 0:
		_way = way
		_against = 0.0
		_since += absf(by)
	else:
		_against += absf(by)
		if _against > 4.0:
			_way = way
			_since = _against
			_against = 0.0
	# In small steps, so that a fast hand skips no wheel.
	var left := absf(by)
	while left > 0.0:
		var moving := lock.turn(way * minf(left, 5.0))
		if moving > _moving:
			sound("casino_back_pickup", DIAL, -5.0, 1.0 + 0.12 * moving)
		_moving = moving
		left -= 5.0
	if lock.number() != _tick and _quiet <= 0.0:
		_tick = lock.number()
		_quiet = 0.035
		sound("casino_back_tick", DIAL, -15.0, randf_range(0.96, 1.04))
	_show()
	_tell()


## Turns the big wheel. It gives only if all three notches are up.
func try_wheel() -> bool:
	if not lock.is_free():
		sound("casino_back_stuck", WHEEL, -3.0)
		var tween := create_tween()
		tween.tween_property(_wheel, "rotation:z", 0.14, 0.06)
		tween.tween_property(_wheel, "rotation:z", 0.0, 0.14)
		var up := range(3).filter(func(i: int) -> bool: return absf(lock.off(i)) <= CasinoBackLock.SLACK).size()
		Captions.say(self, ["It won't give.", "It won't give. One of the three notches is up.", "It won't give. Two of the three notches are up."][up], 3.0)
		return false
	known = true
	_station.leave()
	_swing(true)
	fact("casino_vault")
	Casino.win(self, "vault")
	return true


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		turn(-(event as InputEventMouseMotion).screen_relative.x * 0.11 * Settings.mouse_sensitivity)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				turn(1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				turn(-1.0)
	elif event.is_action_pressed(&"left"):
		turn(roundf(lock.dial) + 1.0 - lock.dial)
		_held = 0.0
	elif event.is_action_pressed(&"right"):
		turn(roundf(lock.dial) - 1.0 - lock.dial)
		_held = 0.0
	elif event.is_action_pressed(&"fire") and _station.is_held():
		try_wheel()


## Held keys turn slowly at first, then faster.
func _process(delta: float) -> void:
	_quiet -= delta
	var way := -signf(snappedf(_station.stick().x, 1.0))
	if way == 0.0:
		if _held > 0.0: # Come to rest on a mark.
			turn(roundf(lock.dial) - lock.dial)
		_held = 0.0
		return
	_held += delta
	if _held > 0.3:
		turn(way * delta * lerpf(14.0, 80.0, clampf((_held - 0.3) / 1.3, 0.0, 1.0)))


func _tell() -> void:
	var round_ := "Left" if _way >= 0 else "Right"
	_station.say_hint("%s, time round: %d      At %d      [A] [D] or mouse  Turn      [Space]  Try the wheel" % [round_, floori(_since / 100.0) + 1, lock.number()])


func _show() -> void:
	_dial.rotation.z = lock.dial * TAU / CasinoBackLock.MARKS
	_port.set_shader_parameter(&"off", Vector3(lock.off(0), lock.off(1), lock.off(2)))


func _swing(now: bool) -> void:
	is_open = now
	if now:
		sound("casino_back_vault", WHEEL, 0.0)
		Captions.say(self, "Six bolts, one after another. The door weighs four tons and moves like a curtain.", 6.0)
	else:
		sound("casino_back_vault", WHEEL, -4.0, 1.25)
	_pose()


func _pose(instant := false) -> void:
	CasinoBackPaper.allow(_station, not known)
	CasinoBackPaper.allow(_swing_handle, known)
	_swing_handle.prompt = "Close the vault" if is_open else "Open the vault"
	var to := OPEN if is_open else 0.0
	if instant:
		_hinge.rotation.y = to
		return
	var tween := create_tween()
	if is_open:
		tween.tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU, 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hinge, "rotation:y", to, 2.2).set_trans(Tween.TRANS_SINE)
	if not is_open:
		tween.tween_property(_wheel, "rotation:z", _wheel.rotation.z + TAU, 1.0).set_trans(Tween.TRANS_SINE)


func _hinge_part(mesh: Mesh, at: Vector3) -> void:
	part(mesh, at, _hinge)


## A disc about MIDDLE, cut off flat above the floor.
func _disc(radius: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i: int in 64:
		var at := Vector2.RIGHT.rotated(TAU * i / 64.0) * radius
		var cut := Vector2(at.x, maxf(at.y + MIDDLE.y, 0.03))
		if outline.is_empty() or outline[-1].distance_to(cut) > 0.001:
			outline.append(cut)
	return outline


func _dial_mesh() -> ArrayMesh:
	var art := BowlingAssembly.new()
	var ink := "#ece2c6 r0.5"
	art.cylinder(0.165, 0.012, Vector3.ZERO, "#17181b r0.5", Vector3(90, 0, 0), 48)
	art.lathe([Vector2(0.075, 0.0), Vector2(0.07, 0.03), Vector2(0.034, 0.036), Vector2(0.032, 0.06), Vector2(0, 0.063)], Vector3.ZERO, "#d9a441 r0.35 m0.75", Vector3(90, 0, 0), 24)
	for i: int in 16:
		var turn := TAU * i / 16.0
		art.box(Vector3(0.006, 0.006, 0.026), Vector3(sin(turn) * 0.0725, cos(turn) * 0.0725, 0.014), "#b8862e r0.35 m0.75", Vector3(0, 0, -rad_to_deg(turn)))
	for i: int in CasinoBackLock.MARKS:
		var turn := TAU * i / CasinoBackLock.MARKS
		var way := Vector3(sin(turn), cos(turn), 0)
		var long := 0.018 if i % 10 == 0 else 0.013 if i % 5 == 0 else 0.008
		art.box(Vector3(0.0022 if i % 5 == 0 else 0.0013, long, 0.0008), way * (0.162 - long / 2.0) + Vector3(0, 0, 0.0064), ink, Vector3(0, 0, -rad_to_deg(turn)))
		if i % 10 == 0:
			art.text(str(i), 0.03, way * 0.122 + Vector3(0, 0, 0.0066), ink, "sign", Vector3(0, 0, -rad_to_deg(turn)))
	return art.build()
