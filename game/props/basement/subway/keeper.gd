class_name SubwayKeeper
extends Prop
## Looks after the floor as a whole: the dripping, trains that are not there, the
## lamps of Tallow Street, and where a player was when the game was saved below
## the elevator's level.

const QUIET := Vector2(50, 140) ## Seconds between things heard far off.

var _next := 40.0
var _ghost: Array[OmniLight3D] = []
var _floors: FloorManager


func _ready() -> void:
	_floors = FloorManager.containing(self)
	# The game puts a returning player no lower than the elevator's floor, which
	# would be on the car's roof.
	_floors.floor_entered.connect(_put_back, CONNECT_ONE_SHOT)
	var up := Vector3(0, 1.5, 0)
	for place: Array in [["loop_subway_drips", Vector3(-10, 0, 27), 26.0, -12.0], ["loop_subway_drips", Vector3(95, -3, 28), 30.0, -9.0], ["loop_subway_drips", Vector3(150, -3, 44), 26.0, -10.0],
			["loop_subway_drips", Vector3(185, -3, 41), 24.0, -8.0], ["loop_subway_water", Vector3(213, -4, 54), 30.0, -6.0], ["loop_subway_drips", Vector3(-62, -3, 30), 22.0, -13.0]]:
		var speaker := loop(place[0], (place[1] as Vector3) + up, place[3], place[2])
		speaker.autoplay = false
		speaker.play(randf() * 5.0)
	for x: float in [178.0, 192.0]:
		var light := lamp(Vector3(x, 0.2, 40.5), Color("b9d8c8"), 1.3, 11.0)
		light.distance_fade_begin = 60.0
		light.distance_fade_length = 20.0
		light.visible = false
		_ghost.append(light)
	FloorManager.when_complete(func() -> void:
		if SubwaySignals.current != null:
			SubwaySignals.current.changed.connect(func(_lever: int) -> void: _show_ghost())
			_show_ghost())
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _show_ghost())


func _show_ghost() -> void:
	var on := SubwaySignals.current != null and SubwaySignals.current.pulled[7] and Basement.of(self).power()
	for light: OmniLight3D in _ghost:
		light.visible = on


func _put_back(level: int) -> void:
	var saved := Save.section("player")
	var at: Variant = saved.get("at")
	if saved.get("in_elevator", false) or int(saved.get("level", 0)) != level or not at is Array or at[1] > -0.05:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var up := Building.elevation(level)
	if player != null and Vector2(player.global_position.x - at[0], player.global_position.z - at[2]).length() < 0.05 and absf(player.global_position.y - up) < 0.1:
		player.place(Vector3(at[0], at[1] + up + 0.02, at[2]))


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = randf_range(QUIET.x, QUIET.y)
	var train := SubwayTrain.current
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if train == null or train.is_moving() or player == null or player.global_position.y > Building.elevation(_floors.base) - 1.5:
		return
	# Always from the end where the car is not.
	var there := Vector3(330, -3, 45) if train.s < 200.0 else Vector3(-60, -3, 24)
	var way := (to_global(there) - player.global_position).limit_length(26.0)
	Sounds.play(self, "subway_far_train", to_local(player.global_position + way), -2.0)
