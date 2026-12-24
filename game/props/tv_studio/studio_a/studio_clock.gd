extends Prop
## Clocks that all agree. The second hand goes round and the minute never comes.

## One name for each clock, set side by side. An empty name shows no plate.
@export var places: Array = ["NEW YORK"]
@export var radius := 0.17
@export var spacing := 0.9

var _seconds: Array[Node3D] = []


func _ready() -> void:
	for i: int in places.size():
		var at := Vector3((i - (places.size() - 1) / 2.0) * spacing, 0, 0)
		var face := pivot(at)
		var rim := cylinder(radius, 0.035, Vector3.ZERO, "#b08a45 r0.3 m1", face)
		rim.rotation.x = PI / 2.0
		cylinder(radius * 0.92, 0.038, Vector3.ZERO, "#e2d8c2 r0.4 g0.25", face).rotation.x = PI / 2.0
		for hour: int in 12:
			var turn := pivot(Vector3(0, 0, 0.0195), face)
			turn.rotation.z = -TAU * hour / 12.0
			box(Vector3(radius * (0.07 if hour % 3 == 0 else 0.035), radius * 0.16, 0.002), Vector3(0, radius * 0.79, 0), "#14213d r0.6", turn)
		_hand(face, radius * 0.5, radius * 0.08, 0.022, "#14213d r0.5", TAU * (5.0 + 59.0 / 60.0) / 12.0)
		_hand(face, radius * 0.74, radius * 0.05, 0.025, "#14213d r0.5", TAU * 59.0 / 60.0)
		_seconds.append(_hand(face, radius * 0.8, radius * 0.02, 0.028, "#d06a28 r0.4", 0.0))
		cylinder(radius * 0.06, 0.012, Vector3(0, 0, 0.026), "#d06a28 r0.4", face).rotation.x = PI / 2.0
		if not String(places[i]).is_empty():
			words(places[i], radius * 0.36, Vector3(0, -radius * 1.33, 0.02), Color("#d9cfb8"), "bold", face)


func _process(_delta: float) -> void:
	var now := fposmod(Time.get_ticks_msec() / 1000.0, 60.0)
	# It steps, with a small overshoot, like a wall clock.
	var step := floorf(now) + minf(1.0, (now - floorf(now)) * 9.0) - 1.0
	for hand: Node3D in _seconds:
		hand.rotation.z = -TAU * step / 60.0


func _hand(face: Node3D, length: float, width: float, out: float, material: String, angle: float) -> Node3D:
	var hand := pivot(Vector3(0, 0, out), face)
	box(Vector3(width, length * 1.15, 0.002), Vector3(0, length * 0.425, 0), material, hand)
	hand.rotation.z = -angle
	return hand
