class_name PlantHoist
extends Prop
## A winding machine for one elevator. The third is the one that can be ridden,
## and its wheel turns with the car. The tower has five shafts and six of these.

const WORKING := 3
const EXTRA := 6

@export var number := 1

var _wheel: Node3D
var _motor: AudioStreamPlayer3D
var _dial: PlantDial
var _speed := 0.0
var _until := 0.0
var _car := 0.3
var _elevator: Elevator


func _ready() -> void:
	_elevator = PlantKit.elevator(self)
	_wheel = pivot(Vector3(0, 1.35, 0.4))
	var made := BowlingAssembly.new()
	var side := Vector3(0, 0, 90)
	made.lathe([Vector2(0.72, -0.2), Vector2(0.86, -0.2), Vector2(0.86, -0.14), Vector2(0.8, -0.12), Vector2(0.8, 0.12), Vector2(0.86, 0.14), Vector2(0.86, 0.2), Vector2(0.72, 0.2), Vector2(0.72, -0.2)], Vector3.ZERO, "#8a2d1c r0.4", side, 44)
	for i: int in 6:
		var a := deg_to_rad(i * 60.0)
		made.box(Vector3(0.12, 0.7, 0.13), Vector3(0, cos(a), sin(a)) * 0.4, "#8a2d1c r0.4", Vector3(i * 60, 0, 0))
	made.cylinder(0.17, 0.44, Vector3.ZERO, PlantKit.BRASS, side)
	made.cylinder(0.08, 1.7, Vector3.ZERO, PlantKit.STEEL, side)
	made.box(Vector3(0.02, 0.18, 0.05), Vector3(0.205, 0.78, 0), "#efe0b0 r0.5") # A chalk mark, to see it turn by.
	part(made.build(), Vector3.ZERO, _wheel)
	var still := BowlingAssembly.new()
	still.text("No. %d" % number, 0.17, Vector3(0, 0.68, 1.43), "#d9b566 r0.4 m0.6", "deco")
	for i: int in 4: # The ropes go up to the shafts. The sixth machine's go down.
		var x := -0.075 + i * 0.05
		if number == EXTRA:
			still.cylinder(0.011, 1.45, Vector3(x, 0.72, 1.21), "#3a3d3d r0.4 m0.6")
		else:
			still.cylinder(0.011, 3.7, Vector3(x, 3.15, 1.21), "#3a3d3d r0.4 m0.6")
			still.cylinder(0.011, 3.7, Vector3(x, 3.15, -0.41), "#3a3d3d r0.4 m0.6")
	if number == EXTRA:
		still.cylinder(0.24, 0.02, Vector3(0, 0.425, 1.21), "#050505 r1")
		still.lathe([Vector2(0.24, 0), Vector2(0.29, 0), Vector2(0.29, 0.03), Vector2(0.24, 0.03)], Vector3(0, 0.42, 1.21), PlantKit.BRASS)
	still.tube([Vector3(-0.95, 1.3, 1.35), Vector3(-0.95, 1.62, 1.35)], 0.03, PlantKit.BRASS)
	part(still.build(), Vector3.ZERO)
	_dial = PlantKit.dial(self, Vector3(-0.95, 1.8, 1.34), 0.2, "CAR", ["B9", "L", "12", "30", "60", "81"] if number != EXTRA else ["", "", "", "", "", "B9"])
	_motor = loop("loop_plant_hoist", Vector3(0, 1.1, 0), -8.0, 16.0)
	_car = fposmod(number * 0.37, 0.9)
	if number == WORKING:
		handle("Send the car", Vector3(0.42, 0.42, 0.12), Vector3(-0.95, 1.8, 1.4), _send)
	elif number == EXTRA:
		handle("Read the dial", Vector3(0.42, 0.42, 0.12), Vector3(-0.95, 1.8, 1.4), func(_player: Player) -> void:
			Captions.say(self, "Six machines. Five shafts. The last mark on this dial is where the others begin."))
		PlantSqueak.add(self, Vector3(0.62, 1.55, 0.4), func() -> bool: return absf(_speed) > 0.05, 0.8)
	else:
		handle("Try the brake", Vector3(0.42, 0.42, 0.12), Vector3(-0.95, 1.8, 1.4), func(_player: Player) -> void:
			sound("plant_clang", Vector3(0, 1, 0), -12.0, 1.2)
			_until = 0.0
			Captions.say(self, "Car %d is somewhere above. The brake holds." % number))


## Runs the empty car to the other level of these halls, to watch the wheel turn.
func _send(_player: Player) -> void:
	sound("plant_relay", Vector3(-0.95, 1.8, 1.4), -4.0)
	if _elevator.destination != 0:
		Captions.say(self, "The car is already moving.")
		return
	_elevator.call_to(-5 if _elevator.level == -4 else -4)


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 24.0):
		if _motor.playing:
			_motor.stop()
		return
	var wanted := 0.0
	if number == WORKING:
		if _elevator.destination != 0 and _elevator.is_shut():
			wanted = 3.4 if _elevator.destination >= _elevator.level else -3.4
		var part_of := _elevator.level / 81.0 * 0.8 + 0.2 if _elevator.level > 0 else 0.2 + _elevator.level * 0.02
		_dial.follow(part_of, delta, 0.0)
	elif number == EXTRA:
		wanted = 0.35 # Never faster, and never still.
		_dial.follow(0.985 + 0.02 * sin(Time.get_ticks_msec() * 0.0004), delta, 0.0)
	else:
		_until -= delta
		if _until < -20.0 and randf() < delta * 0.05: # Somebody upstairs, one would think.
			_until = randf_range(4.0, 11.0)
		if _until > 0.0:
			wanted = 3.0 if number % 2 == 0 else -3.0
		_car = clampf(_car + _speed * delta * 0.01, 0.05, 0.95)
		_dial.follow(_car, delta, 0.0)
	_speed = move_toward(_speed, wanted, delta * 2.2)
	_wheel.rotate_x(_speed * delta)
	var heard := absf(_speed) > 0.05
	if heard != _motor.playing:
		_motor.playing = heard
	_motor.pitch_scale = clampf(absf(_speed) / 3.2, 0.3, 1.1)
	_motor.volume_db = -8.0 if number != EXTRA else -17.0
