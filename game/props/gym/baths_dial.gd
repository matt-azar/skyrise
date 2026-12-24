class_name GymBathsDial
extends Node3D
## A combination dial of forty numbers. Right to the first, left to the second,
## right to the third, then pull. One number off is close enough.

signal opened

const COUNT := 40
const HOLD := 0.32 # Seconds before a held key repeats.
const RATE := 0.055

var code: Array[int] = []
var station: PropStation
var shown := 0
var stops: Array[int] = [] ## Where the dial turned back.

var _wheel: Node3D
var _way := 0
var _held := 0.0


func _ready() -> void:
	var body := BowlingAssembly.new()
	body.cylinder(0.036, 0.012, Vector3(0, 0, 0.006), "chrome", Vector3(90, 0, 0), 32)
	body.prism(PackedVector2Array([Vector2(-0.004, 0.0355), Vector2(0.004, 0.0355), Vector2(0, 0.0295)]), 0.001, Vector3(0, 0, 0.0128), "#e4572e r0.4")
	_add(body, self)
	_wheel = Node3D.new()
	add_child(_wheel)
	var wheel := BowlingAssembly.new()
	wheel.cylinder(0.029, 0.006, Vector3(0, 0, 0.015), "#1d1f24 r0.35", Vector3(90, 0, 0), 40)
	wheel.cylinder(0.0105, 0.016, Vector3(0, 0, 0.022), "chrome", Vector3(90, 0, 0), 20)
	for i: int in COUNT:
		var turn := -TAU * i / COUNT
		var long := 0.0045 if i % 5 == 0 else 0.0025
		wheel.box(Vector3(0.0006, long, 0.0002), Vector3(-sin(turn), cos(turn), 0) * (0.0282 - long / 2.0) + Vector3(0, 0, 0.0182), "#f1ece0 r0.6", Vector3(0, 0, rad_to_deg(turn)))
		if i % 5 == 0:
			wheel.text(str(i), 0.0062, Vector3(-sin(turn), cos(turn), 0) * 0.0195 + Vector3(0, 0, 0.0182), "#f1ece0 r0.6", "bold", Vector3(0, 0, rad_to_deg(turn)))
	_add(wheel, _wheel)
	set_process(false)


func _add(parts: BowlingAssembly, to: Node3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = parts.build()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 9.0
	to.add_child(node)


func wire() -> void:
	station.began.connect(func() -> void:
		stops.clear()
		_way = 0
		set_process(true))
	station.finished.connect(func() -> void: set_process(false))
	station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			turn(-1)
		elif event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"fire") and not event.is_echo():
			pull())


## Turns by one number. 1 is right, clockwise, which counts down.
func turn(way: int) -> void:
	if _way != 0 and way != _way:
		stops.append(shown)
	_way = way
	_held = -HOLD
	_step()


func pull() -> void:
	if stops.size() >= 2 and _near(stops[-2], code[0]) and _near(stops[-1], code[1]) and _near(shown, code[2]):
		Sounds.play(self, "bowling_key", Vector3.ZERO, -4.0)
		station.leave()
		opened.emit()
		return
	Sounds.play(self, "bowling_locked", Vector3.ZERO, -8.0)
	stops.clear()
	_way = 0
	station.say_hint("No.  Right to the first number, left to the second, right to the third, then pull.")


func _near(one: int, other: int) -> bool:
	var away := posmod(one - other, COUNT)
	return mini(away, COUNT - away) <= 1


func _step() -> void:
	shown = posmod(shown - _way, COUNT)
	_wheel.rotation.z = TAU * shown / COUNT
	Sounds.play(self, "hotel_safe_tick", Vector3.ZERO, -16.0, 1.2)


func _process(delta: float) -> void:
	var stick := station.stick().x
	if _way == 0 or signf(stick) != signf(_way) or absf(stick) < 0.5:
		return
	_held += delta
	while _held > RATE:
		_held -= RATE
		_step()
