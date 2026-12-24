class_name SuburbTricycle
extends Prop
## A tricycle with a bell. It never moves while anyone looks, and it is never
## where it was left.

## Where it may be found: x, z and the way it faces.
@export var places: Array = [[2.5, 5.3, 215.0], [-3.6, 5.0, 80.0], [-9.1, -2.0, 0.0], [6.0, 1.9, 300.0], [2.4, -8.1, 95.0]]

var place := 0

var _bar: Node3D
var _wheels: Array[Node3D] = []


func _ready() -> void:
	remember()
	const RED := "#b3322c r0.3"
	const STEEL := "#c8ccce r0.3 m0.8"
	tube([Vector3(0, 0.44, 0.2), Vector3(0, 0.34, 0.08), Vector3(0, 0.21, -0.12), Vector3(0, 0.17, -0.27)], 0.02, RED)
	tube([Vector3(-0.2, 0.12, -0.28), Vector3(0.2, 0.12, -0.28)], 0.012, STEEL)
	box(Vector3(0.3, 0.015, 0.13), Vector3(0, 0.18, -0.3), RED)
	lathe([Vector2(0, 0), Vector2(0.1, 0.01), Vector2(0.11, 0.04), Vector2(0.05, 0.05), Vector2(0, 0.045)], Vector3(0, 0.36, -0.12), "#22242a r0.5")
	tube([Vector3(0, 0.24, -0.09), Vector3(0, 0.37, -0.12)], 0.012, STEEL)
	_bar = pivot(Vector3(0, 0, 0.24))
	tube([Vector3(0, 0.17, 0.02), Vector3(0, 0.56, -0.05)], 0.014, RED, _bar)
	tube([Vector3(-0.19, 0.58, -0.12), Vector3(-0.1, 0.58, -0.05), Vector3(0.1, 0.58, -0.05), Vector3(0.19, 0.58, -0.12)], 0.011, STEEL, _bar)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.185, 0.58, -0.115), Vector3(side * 0.23, 0.58, -0.15)], 0.016, "#f1efe8 r0.6", _bar)
		for k: int in 5:
			tube([Vector3(side * 0.23, 0.58, -0.15), Vector3(side * (0.25 + 0.01 * k), 0.46 + 0.02 * (k % 2), -0.14 - 0.02 * k)], 0.002, "#d8a824 r0.5" if k % 2 else "#a9c0d9 r0.5", _bar)
	_wheel(Vector3(0, 0.17, 0.02), 0.17, _bar)
	_wheel(Vector3(-0.2, 0.12, -0.28), 0.12, self)
	_wheel(Vector3(0.2, 0.12, -0.28), 0.12, self)
	lathe([Vector2(0.026, 0), Vector2(0.024, 0.016), Vector2(0.0, 0.026)], Vector3(0.075, 0.592, -0.055), "chrome", _bar)
	handle("Ring the bell", Vector3(0.42, 0.24, 0.24), Vector3(0, 0.56, 0.14), func(_player: Player) -> void:
		sound("suburb_trike", Vector3(0, 0.6, 0.2), -6.0)
		SuburbTown.of(self).tell(&"trike")
		create_tween().tween_property(_bar, ^"rotation:y", randf_range(-0.5, 0.5), 0.3))
	SuburbTown.of(self).whenever_unseen(self, 31.0, Vector3(0, 0.3, 0), wander)
	_stand()


func capture() -> Variant:
	return place


func restore(state: Variant) -> void:
	place = int(state) % places.size()
	_stand()


## Goes somewhere else, if that is out of sight too.
func wander() -> void:
	var town := SuburbTown.of(self)
	var next := (place + 1 + randi() % (places.size() - 1)) % places.size()
	var spot := (get_parent() as Node3D).to_global(Vector3(places[next][0], 0.3, places[next][1]))
	if town.distance_to_player(self) > 3.0 and not town.is_watched(spot) and town.player().global_position.distance_to(spot) > 3.0:
		place = next
		_stand()


func _stand() -> void:
	position = Vector3(places[place][0], position.y, places[place][1])
	rotation.y = deg_to_rad(float(places[place][2]))
	_bar.rotation.y = 0.4 if place % 2 == 0 else -0.3


func _wheel(at: Vector3, radius: float, parent: Node3D) -> void:
	var wheel := pivot(at, parent)
	wheel.rotation.z = PI / 2.0
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * (radius - 0.014))
	tube(rim, 0.015, "#22242a r0.8", wheel)
	cylinder(0.022, 0.05, Vector3.ZERO, "#c8ccce r0.3 m0.8", wheel)
	for i: int in 4:
		var way := Vector3(cos(PI * i / 4.0), 0, sin(PI * i / 4.0)) * (radius - 0.02)
		tube([-way, way], 0.003, "#c8ccce r0.3 m0.8", wheel)
	_wheels.append(wheel)
