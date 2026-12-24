class_name HauntedServantBells
extends HauntedProp
## Bells on springs, one for each room upstairs and down. Now and then one
## rings, though nobody is in the room to ring it. Ring one, and the room
## answers.
##
## Sends the news "table_bell" {"room": "Nursery"}.

var _springs: Array[Node3D] = []
var _swing: Array[float] = []
var _left := 60.0
var _time := 0.0


func _ready() -> void:
	var rooms: Array = HauntedSupper.data().bells
	for i: int in rooms.size():
		var x := -0.655 + 0.187 * i
		var spring := pivot(Vector3(x, 0.11, 0.03))
		var coil: Array[Vector3] = []
		for k: int in 25:
			coil.append(Vector3(cos(k * 0.62) * (0.004 + k * 0.0012), sin(k * 0.62) * (0.004 + k * 0.0012), 0.0))
		coil.append(Vector3(0, -0.06, 0.03))
		coil.append(Vector3(0, -0.075, 0.05))
		tube(coil, 0.0022, "haunted_iron", spring)
		var bell := lathe([Vector2(0.034, 0), Vector2(0.033, 0.004), Vector2(0.022, 0.018), Vector2(0.019, 0.036), Vector2(0.008, 0.046), Vector2(0, 0.047)], Vector3(0, -0.145, 0.055), "#a07a38 r0.3 m0.75", spring)
		bell.scale = Vector3.ONE * 1.5
		ball(0.01, Vector3(0, -0.148, 0.055), "haunted_iron", spring)
		_springs.append(spring)
		_swing.append(0.0)
		box(Vector3(0.16, 0.045, 0.002), Vector3(x, -0.137, 0.028), "#d8ceb0 r1")
		var label := words(rooms[i], 0.03, Vector3(x, -0.137, 0.031), Color("2a1a14"), "serif_bold")
		label.visibility_range_end = 9.0
		handle("Ring for the " + String(rooms[i]).to_lower(), Vector3(0.17, 0.36, 0.12), Vector3(x, 0, 0.06), func(_by: Player) -> void:
			ring(i)
			create_tween().tween_callback(_answer.bind(i)).set_delay(randf_range(2.5, 4.0)))
	HauntedSupper.hear(self, _on_news)


func ring(i: int, volume_db := -10.0) -> void:
	_swing[i] = 0.5
	sound("greenhouse_bell" if i % 2 else "order_bell", _springs[i].position, volume_db, 0.7 + 0.06 * i)
	HauntedSupper.tell(self, &"table_bell", {"room": HauntedSupper.data().bells[i]})


func _answer(i: int) -> void:
	ring(i, -14.0)
	Captions.say(self, ["It rings back, twice as long.", "Somebody up there agrees.", "It rings back. The %s is empty." % String(HauntedSupper.data().bells[i]).to_lower(), "It rings back, very politely."].pick_random())


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"table_all_bells":
		var peal := create_tween()
		for k: int in 16:
			peal.tween_callback(ring.bind(k * 3 % 8, -13.0))
			peal.tween_interval(0.16)
	elif what == &"rested":
		var room := {"pip": 4, "odile": 1, "josiah": 3, "adelaide": 5, "finch": 6, "ambrose": 7}.get(about.get("spirit", ""), -1) as int
		if room >= 0:
			ring(room, -16.0)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _springs.size():
		if _swing[i] > 0.002:
			_swing[i] *= exp(-1.1 * delta)
			_springs[i].rotation = Vector3(0, sin(_time * 21.0 + i) * _swing[i] * 0.5, sin(_time * 17.0 + i) * _swing[i])
	_left -= delta
	if _left < 0.0:
		_left = randf_range(70.0, 160.0)
		var house := HauntedHouse.of(self)
		if house != null and house.distance(global_position) < 12.0 and not house.is_at_peace():
			ring(randi() % 8, -14.0)
