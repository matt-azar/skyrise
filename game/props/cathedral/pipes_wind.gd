class_name CathedralPipesWind
extends Prop
## The blower in the crypt, which fills the organ's reservoirs, and the wind itself. Others ask it for `air` and
## hear `air_changed`. Switched off, the reservoirs sink over a few minutes. The hand bellows can hold them up.

signal air_changed(air: float)
signal blower_changed(on: bool)

const ENOUGH := 0.2 # Below this the pipes will not speak.
const TICK := 0.5
const LASTS := 240.0 # Seconds from full to empty with no notes played.
const PER_NOTE := 0.004
const SPIN_UP := 3.2
const NEAR := 12.0

## Where the fan's wheel turns and where the switch hangs, from the prop's origin.
@export var wheel_at := Vector3(-0.62, 0.95, 0.34)
@export var switch_at := Vector3(1.75, 1.35, -0.55)

var blower := true
var air := 1.0

var _speed := 1.0 # Of the fan, 0 to 1.
var _was_on := true
var _raising := false # The player has done something about it.
var _wheel: Node3D
var _belt: Node3D
var _lever: Node3D
var _lamp: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _handle: Interactable
var _clock: Timer
var _here: Cathedral


func _init() -> void:
	add_to_group(CathedralPipesKit.WIND)


func _ready() -> void:
	_make_wheel()
	_make_switch()
	_hum = loop("loop_cathedral_pipes_blower", Vector3(0, 0.9, 0), -9.0, 15.0)
	_clock = Timer.new()
	_clock.wait_time = TICK
	_clock.timeout.connect(_tick)
	add_child(_clock)
	_clock.start()
	set_process(false)
	_here = Cathedral.of(self)
	if _here != null:
		_here.news.connect(_on_news)
		if _here.is_restored:
			_recall()
		else:
			_here.restored.connect(_recall)
	_show_switch(true)


func is_on() -> bool:
	return air >= ENOUGH


func _recall() -> void:
	blower = bool(_here.memory.get("pipes_blower", true))
	air = float(_here.memory.get("pipes_air", 1.0))
	_speed = 1.0 if blower else 0.0
	_was_on = is_on()
	_here.memory["wind"] = _was_on
	_show_switch(true)
	air_changed.emit(air)
	blower_changed.emit(blower)


## From the hand bellows, or anything else that pushes wind in.
func fill(amount: float) -> void:
	_raising = true
	_set_air(air + amount)


func throw_switch() -> void:
	blower = not blower
	_raising = _raising or blower
	sound("cathedral_pipes_switch", switch_at, -4.0)
	sound("cathedral_pipes_start" if blower else "cathedral_pipes_stop", Vector3(0, 0.9, 0), -8.0)
	if _here != null:
		_here.memory["pipes_blower"] = blower
	_show_switch(false)
	blower_changed.emit(blower)
	_tick()


func _tick() -> void:
	if blower:
		if _speed > 0.8 and air < 1.0:
			_set_air(air + 0.09)
	elif air > 0.0:
		_set_air(air - TICK / LASTS)
	var near := CathedralPipesKit.is_near(self, NEAR)
	set_process(near and (blower or _speed > 0.0))
	if not near:
		_speed = 1.0 if blower else 0.0
	if near and blower and not _hum.playing:
		_hum.play()
	elif not near and _hum.playing:
		_hum.stop()


func _set_air(now: float) -> void:
	air = clampf(now, 0.0, 1.0)
	if _here != null:
		_here.memory["pipes_air"] = air
	air_changed.emit(air)
	if is_on() == _was_on:
		return
	_was_on = is_on()
	if _here != null:
		_here.memory["wind"] = _was_on
		_here.tell(&"wind", {"on": _was_on})
	if _was_on and _raising:
		_raising = false
		Cathedral.keep(self, "wind")


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 1.0 if blower else 0.0, delta / SPIN_UP)
	_wheel.rotate_z(-delta * _speed * 17.0)
	_belt.rotate_z(-delta * _speed * 31.0)
	_hum.pitch_scale = maxf(0.3, 0.45 + 0.55 * _speed)
	_hum.volume_db = -9.0 + linear_to_db(maxf(_speed, 0.02))
	if _speed <= 0.0:
		_hum.stop()
		set_process(false)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"organ_note" and not blower and bool(about.get("down", false)):
		_set_air(air - PER_NOTE)


func _make_wheel() -> void: # Behind the round grille, and the motor's pulley.
	_wheel = pivot(wheel_at)
	for i: int in 6:
		var blade := box(Vector3(0.07, 0.24, 0.05), Vector3.ZERO, "#6d2f24 r0.5 m0.3", _wheel)
		blade.rotation = Vector3(0.5, 0, TAU * i / 6.0)
		blade.position = Vector3(0, 0.15, 0).rotated(Vector3.BACK, TAU * i / 6.0)
	cylinder(0.06, 0.07, Vector3.ZERO, "#a8843f r0.32 m0.9", _wheel).rotation.x = PI / 2.0
	_belt = pivot(Vector3(0.95, 0.62, 0.45))
	cylinder(0.11, 0.09, Vector3.ZERO, "#25272a r0.4 m0.7", _belt).rotation.x = PI / 2.0
	for i: int in 3:
		var spoke := box(Vector3(0.17, 0.025, 0.012), Vector3(0, 0, 0.047), "#a8843f r0.32 m0.9", _belt)
		spoke.rotation.z = PI * i / 3.0


func _make_switch() -> void:
	_lever = pivot(switch_at + Vector3(0, -0.06, 0.05))
	for side: float in [-0.035, 0.035]:
		box(Vector3(0.014, 0.17, 0.02), Vector3(side, 0.085, 0), "#b4693a r0.3 m0.9", _lever)
	box(Vector3(0.1, 0.02, 0.025), Vector3(0, 0.17, 0), "#1b1a19 r0.4", _lever)
	cylinder(0.014, 0.09, Vector3(0, 0.21, 0.0), "#1b1a19 r0.4", _lever)
	_lamp = ball(0.022, switch_at + Vector3(0.0, 0.24, 0.04), "#5a1512 r0.3")
	_handle = handle("", Vector3(0.3, 0.42, 0.16), switch_at + Vector3(0, 0.03, 0.08), func(_player: Player) -> void: throw_switch())
	_handle.name = "Switch"


func _show_switch(instant: bool) -> void:
	_handle.prompt = "Stop the blower" if blower else "Start the blower"
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.044, Blocks.material("#ffb35c g3" if blower else "#5a1512 r0.3"))
	var turn := 0.0 if blower else 1.9
	if instant:
		_lever.rotation.x = turn
	else:
		create_tween().tween_property(_lever, "rotation:x", turn, 0.14)
