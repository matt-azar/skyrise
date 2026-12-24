class_name HauntedClockworkBird
extends Prop
## A clockwork bird in a brass cage. Wind it and it sings. Open the door and it
## flies a round of the room, and comes home when nobody is looking.

const PERCH := Vector3(0, 1.215, 0)

var is_open := false
var is_out := false

var _bird: Node3D
var _wings: Array[Node3D] = []
var _head: Node3D
var _key: Node3D
var _door: Node3D
var _door_handle: Interactable
var _song: AudioStreamPlayer3D
var _flight: Tween
var _flaps := 0.0
var _time := 0.0


func _ready() -> void:
	remember()
	_bird = pivot(PERCH)
	var brass := "#9a7434 r0.3 m0.9"
	HotelFood.ball(_bird, Vector3(0.05, 0.052, 0.085), Vector3(0, 0.035, 0), brass, 16)
	_head = pivot(Vector3(0, 0.068, 0.035), _bird)
	HotelFood.ball(_head, Vector3(0.036, 0.034, 0.038), Vector3.ZERO, brass, 14)
	HotelFood.turned(_head, [0.007, 0.0, 0.0, 0.024], Vector3(0, -0.003, 0.016), "haunted_iron", 8).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		HotelFood.ball(_head, Vector3.ONE * 0.007, Vector3(side * 0.014, 0.004, 0.011), "#b02018 r0.05 g0.8", 8)
		var wing := pivot(Vector3(side * 0.02, 0.045, 0), _bird)
		for k: int in 3:
			HotelFood.ball(wing, Vector3(0.05, 0.004, 0.022), Vector3(side * 0.024, -0.004 * k, -0.018 * k), "#5a7a6a r0.35 m0.8" if k % 2 else brass, 8)
		wing.rotation.z = side * -1.2
		_wings.append(wing)
		HotelFood.bar(_bird, [Vector3(side * 0.01, 0.014, 0.005), Vector3(side * 0.01, -0.008, 0.008)], 0.0015, "haunted_iron")
	for k: int in 3:
		HotelFood.ball(_bird, Vector3(0.014, 0.004, 0.06), Vector3(-0.01 + 0.01 * k, 0.03, -0.06), "#5a7a6a r0.35 m0.8", 8)
	_key = pivot(Vector3(0.0, 0.05, -0.036), _bird)
	HotelFood.bar(_key, [Vector3.ZERO, Vector3(0, 0.012, -0.012)], 0.002, brass)
	HotelFood.ball(_key, Vector3(0.022, 0.013, 0.003), Vector3(0, 0.018, -0.016), brass, 8)
	_door = pivot(Vector3(-0.06, 1.05, 0.178))
	for i: int in 4:
		HotelFood.bar(_door, [Vector3(0.04 * i, 0, 0), Vector3(0.04 * i, 0.13, 0)], 0.0028, "haunted_brass")
	for y: float in [0.0, 0.13]:
		HotelFood.bar(_door, [Vector3(0, y, 0), Vector3(0.12, y, 0)], 0.0035, "haunted_brass")
	_door_handle = handle("", Vector3(0.14, 0.16, 0.05), Vector3(0.06, 0.065, 0), func(_by: Player) -> void: open(not is_open), _door)
	handle("Wind the bird", Vector3(0.46, 0.34, 0.46), Vector3(0, 1.4, 0), func(_by: Player) -> void: wind())
	_song = AudioStreamPlayer3D.new()
	_song.stream = Sounds.stream("haunted_table_bird")
	_song.bus = Sounds.ROOM_BUS
	_song.volume_db = -8.0
	_song.max_distance = 16.0
	_bird.add_child(_song)
	HauntedHouse.behind_back(self, 3.0, PERCH, func() -> void:
		if is_out and (_flight == null or not _flight.is_running()) and not HauntedHouse.of(self).is_watched(_bird.global_position):
			_home())
	open(false, 0.0)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	open(bool(state), 0.0)


func open(now: bool, seconds := 0.4) -> void:
	is_open = now
	_door_handle.prompt = "Shut the cage" if now else "Open the cage"
	var angle := -2.2 if now else 0.0
	if seconds > 0.0:
		sound("greenhouse_chest", Vector3(0, 1.1, 0.2), -18.0, 1.8)
		create_tween().tween_property(_door, ^"rotation:y", angle, seconds)
	else:
		_door.rotation.y = angle


func wind() -> void:
	if is_out:
		Captions.say(self, "The perch is empty, and still swinging.")
		return
	if _song.playing:
		return
	sound("foley_ratchet", PERCH, -14.0, 1.7)
	create_tween().tween_property(_key, ^"rotation:z", _key.rotation.z + TAU * 2.0, 1.2)
	create_tween().tween_callback(func() -> void:
		_song.play()
		if is_open:
			_fly()
		elif randf() < 0.5:
			Captions.say(self, "It looks at the little door while it sings.")).set_delay(1.2)


func _fly() -> void:
	is_out = true
	_flaps = 1.0
	_flight = create_tween()
	var out := Vector3(0, 1.12, 0.32)
	_flight.tween_property(_bird, ^"position", out, 0.5).set_trans(Tween.TRANS_SINE)
	var start := to_global(out)
	var middle := Vector3(16.0, start.y + 1.2, 10.5) # Round the fountain, under the ribs.
	if HauntedHouse.of(self) != null:
		middle = (HauntedHouse.of(self).get_parent() as Node3D).to_global(Vector3(16.0, 0, 10.5))
		middle.y = start.y + 1.2
	var from := atan2(start.z - middle.z, start.x - middle.x)
	_flight.tween_method(func(t: float) -> void:
		var angle := from + t * TAU * 2.0
		var wide := lerpf(Vector2(start.x - middle.x, start.z - middle.z).length(), 2.7, smoothstep(0.0, 0.12, t))
		var at := middle + Vector3(cos(angle) * wide, -1.2 * (1.0 - smoothstep(0.0, 0.1, t)) + 0.25 * sin(t * 30.0), sin(angle) * wide * 1.25)
		var way := at - _bird.global_position
		_bird.global_position = at
		if way.length() > 0.001:
			_bird.global_rotation.y = atan2(way.x, way.z), 0.0, 1.0, 13.0)
	# It settles on the fountain's lily.
	_flight.tween_property(_bird, ^"global_position", (HauntedHouse.of(self).get_parent() as Node3D).to_global(Vector3(16.3, 0, 10.2)) + Vector3(0, global_position.y + 1.47, 0) if HauntedHouse.of(self) != null else start, 1.2).set_trans(Tween.TRANS_SINE)
	_flight.tween_callback(func() -> void: _flaps = 0.0)


func _home() -> void:
	is_out = false
	_flaps = 0.0
	_bird.transform = Transform3D(Basis.IDENTITY, PERCH)


func _process(delta: float) -> void:
	_time += delta
	var fold := 1.2 if _flaps == 0.0 else 0.1 + 0.8 * sin(_time * 38.0)
	for i: int in 2:
		_wings[i].rotation.z = (-1.0 if i == 0 else 1.0) * -fold
	if _song.playing:
		_head.rotation = Vector3(0.25 * sin(_time * 9.0), 0.5 * sin(_time * 2.7), 0)
