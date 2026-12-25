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
	part(SuburbKit.mesh("street/tricycle", "frame"), Vector3.ZERO)
	_bar = pivot(Vector3(0, 0, 0.24))
	part(SuburbKit.mesh("street/tricycle", "bar"), Vector3.ZERO, _bar)
	_wheel(Vector3(0, 0.17, 0.02), "wheel_front", _bar)
	_wheel(Vector3(-0.2, 0.12, -0.28), "wheel_back", self)
	_wheel(Vector3(0.2, 0.12, -0.28), "wheel_back", self)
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


func _wheel(at: Vector3, id: String, parent: Node3D) -> void:
	var wheel := pivot(at, parent)
	wheel.rotation.z = PI / 2.0
	part(SuburbKit.mesh("street/tricycle", id), Vector3.ZERO, wheel)
	_wheels.append(wheel)
