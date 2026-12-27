extends Prop
## The four-meter platform off the track. Anyone may simply walk off the end.

var _station: PropStation
var _dive: GymPoolDive


func _ready() -> void:
	var sign_words := words("4 METERS", 0.17, Vector3(0, -0.09, -2.402), Color("f1ece0"), "round")
	sign_words.rotation.y = PI
	for x: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.3, 0.44), Vector3(x * 0.735, 0.72, -0.32), GymClub.COBALT)
		words("ONE AT\nA TIME", 0.075, Vector3(x * 0.728, 0.72, -0.32), Color("f1ece0"), "round").rotation.y = -x * PI / 2.0
	_station = station("Stand at the edge", "[W]  Dive     [S]  Dive backward     [D]  Cannonball     [Esc]  Step back",
			Vector3(1.3, 1.2, 0.4), Vector3(0, 0.6, -2.2), Vector3(0, 1.67, -2.28), Vector3(0, -2.6, -6.5))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_station.aim(global_transform * Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 1.67, -2.28)))
		GymPoolDive.explain(self))
	_dive = GymPoolDive.new()
	_dive.pool = GymPool.of(self)
	add_child(_dive)


func _on_pressed(event: InputEvent) -> void:
	if _dive.is_busy() or event.is_echo():
		return
	for way: Array in [[&"forward", "forward", 1.7], [&"back", "back", 1.2], [&"right", "bomb", 1.5]]:
		if event.is_action_pressed(way[0]):
			var pool := GymPool.of(self)
			sound("gym_pool_thunk", Vector3(0, 0, -2.2), -8.0)
			_dive.begin(_station, pool.to_local(_station.view.global_position), Vector3(0, 2.5, way[2]), PI if way[1] != "back" else 0.0, way[1])
			return
