extends Prop
## The watch desk in the tower: one large screen that shows any camera in the
## building, and eight small ones that wander by themselves.

const BY_THEMSELVES := 7.0 # Seconds before one of the small screens moves on.
const TOP := 0.76

var net: SecurityNet

var _station: SecurityWatch
var _small: PackedInt32Array = []
var _wait := 3.0


func _ready() -> void:
	net = SecurityNet.of(self)
	_station = SecurityWatch.new()
	_station.name = "Station"
	_station.position = Vector3(0, TOP + 0.43, -0.13)
	_station.rotation.x = deg_to_rad(-6.0)
	add_child(_station)
	FloorManager.when_complete(_fill_small)


func _fill_small() -> void:
	var places: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, -side * 0.5) * Basis(Vector3.RIGHT, deg_to_rad(-6.0))
		for i: int in 4:
			var at := Vector3(side * (0.86 + (i % 2) * 0.4), TOP + 0.19 + (i / 2) * 0.33, 0.0)
			at.z = -0.13 + (absf(at.x) - 0.6) * 0.5
			places.append(global_transform * Transform3D(turn, at))
	var wall := net.get_parent().get_node_or_null(^"Wall")
	if wall != null:
		_small = wall.call(&"add_screens", places, Vector2(0.38, 0.2375)) as PackedInt32Array


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _small.is_empty() or not net.is_loaded:
		return
	_wait = BY_THEMSELVES / 3.0
	net.get_parent().get_node(^"Wall").call(&"show_on", _small[randi() % _small.size()], randi() % net.cameras.size())
