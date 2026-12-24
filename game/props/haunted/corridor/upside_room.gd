class_name HauntedUpsideRoom
extends HauntedProp
## Room 2. Its furniture stands on the ceiling, all but one chair. Sit in that
## and the view turns over, and then the room is the right way up and the player
## walks on what used to be the ceiling. The chair overhead, or the door, turns
## it back.
##
## Nobody really walks on the ceiling. The furniture is one node, and it is that
## which turns over while the player's eyes are shut.

signal turned(over: bool)

const GROUP := &"haunted_upside"
const TALL := 3.1
const OVER := Transform3D(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, TALL, 0))
const CHAIR := Vector3(2.5, 0, -0.5) ## In the room as it really is.
const CHAIR_YAW := -PI / 2.0 - 0.35
const EYE := Vector3(0, 1.2, 0.1)
const PAUSE := 1.1
const ROLL := 3.4
const TABLE := Vector3(1.5, 0.762, -0.3)
const MARBLES := 14
const PIECES := "res://game/props/generated/haunted_corridor_rooms_%s.tscn"
## Loaded with the floor, in the background, so that arriving here doesn't stop
## the game while they are read.
const EARLY: Array[PackedScene] = [
		preload("res://game/props/generated/haunted_corridor_rooms_furniture.tscn"),
		preload("res://game/props/generated/haunted_corridor_rooms_your_chair.tscn"),
		preload("res://game/props/generated/haunted_corridor_rooms_overdoor.tscn")]

var is_over := false

var _set: Node3D
var _chair: Node3D
var _doorway: Node3D
var _door: Door
var _station: PropStation
var _look := Vector2.ZERO
var _time := -1.0
var _marbles: Array[MeshInstance3D] = []
var _next := 0
var _tea: MeshInstance3D
var _stream: MeshInstance3D
var _pot: Node3D
var _pouring := false


func _ready() -> void:
	add_to_group(GROUP)
	_set = pivot(Vector3.ZERO)
	_set.transform = OVER
	_add("furniture", Transform3D.IDENTITY)
	_chair = _add("your_chair", OVER * Transform3D(Basis(Vector3.UP, CHAIR_YAW), CHAIR))
	_add_station()
	_add_lamps()
	_add_tea()
	_add_marbles()
	var letter := Document.new()
	letter.text = "haunted_corridor/ceiling"
	letter.position = Vector3(-4.5, 0.768, 1.35)
	letter.rotation.y = PI / 2.0 + 0.15
	_set.add_child(letter)
	_doorway = _instance("overdoor")
	_doorway.position = Vector3(0, 0, 3.675)
	_doorway.rotation.y = PI
	add_child(_doorway)
	handle("Reach for the door", Vector3(1.0, 1.6, 0.12), Vector3(0, 1.75, 0.08), func(player: Player) -> void: _leave_by_door(player), _doorway)
	_place_doorway()
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_find_door)


## Turns the room over at once. Tests and the door use it.
func turn(over: bool) -> void:
	is_over = over
	_set.transform = Transform3D.IDENTITY if over else OVER
	if over and _door != null:
		_door.close(true)
	_place_doorway()
	_station.prompt = "Reach up and sit down" if over else "Sit down"
	turned.emit(over)


func _process(delta: float) -> void:
	if is_over and not _station.in_use():
		var house := HauntedHouse.of(self)
		if house != null and house.player_place() != "north": # They left some other way.
			turn(false)
	if _time < 0.0:
		return
	_time += delta
	var share := smoothstep(0.0, 1.0, (_time - PAUSE) / ROLL)
	_aim(PI * (1.0 - share if is_over else share))
	if _time > PAUSE + ROLL + 0.5:
		_time = -1.0
		HauntedBlink.over(self, _arrive)


## The view from the chair, rolled by some angle about the way the player faces.
func _aim(roll: float) -> void:
	var seated := Transform3D(Basis(Vector3.UP, CHAIR_YAW), CHAIR) * Transform3D(Basis(Vector3.UP, PI), EYE)
	seated.basis = seated.basis * Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, _look.y) * Basis(Vector3.BACK, roll)
	_station.aim(global_transform * (OVER * seated if is_over else seated))


func _arrive() -> void:
	var player := _station.player
	if player == null:
		return
	turn(not is_over)
	_aim(PI if is_over else 0.0)
	var forward := -_station.view.global_basis.z
	var spot := OVER * CHAIR if is_over else CHAIR + Basis(Vector3.UP, CHAIR_YAW) * Vector3(-0.75, 0, 0.35)
	player.place(to_global(Vector3(spot.x, 0.02, spot.z)), atan2(-forward.x, -forward.z), clampf(asin(forward.y), -0.6, 0.6))
	_station.leave()
	Captions.say(self, "There. Mind the lamp." if is_over else "And back.")
	fact("haunted_upside_down")


func _leave_by_door(player: Player) -> void:
	if not is_over:
		return
	HauntedBlink.over(self, func() -> void:
		turn(false)
		player.place(to_global(Vector3(0, 0.02, 2.7)), PI, 0.0)
		if _door != null:
			_door.open(player.global_position))


func _begin_turning() -> void:
	_time = 0.0
	_look = Vector2.ZERO
	sound("haunted_corridor_turn", Vector3(0, 1.5, 0), -3.0)


## Looking round while it happens.
func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var by := -motion.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_look = Vector2(clampf(_look.x + by.x, -1.3, 1.3), clampf(_look.y + by.y, -0.7, 0.7))


func _place_doorway() -> void:
	_doorway.visible = is_over
	_doorway.process_mode = Node.PROCESS_MODE_INHERIT if is_over else Node.PROCESS_MODE_DISABLED


func _find_door() -> void:
	for node: Node in get_parent().get_parent().find_children("*", "Door", true, false):
		if to_local((node as Node3D).global_position).distance_to(Vector3(0, 0, 3.75)) < 0.4:
			_door = node as Door


# --- What is in it


func _instance(id: String) -> Node3D:
	return (load(PIECES % id) as PackedScene).instantiate() as Node3D


func _add(id: String, at: Transform3D) -> Node3D:
	var made := _instance(id)
	made.transform = at
	_set.add_child(made)
	return made


func _add_station() -> void:
	_station = station("Sit down", "", Vector3(0.72, 1.1, 0.7), Vector3.ZERO, Vector3.ZERO, Vector3.FORWARD)
	remove_child(_station)
	_chair.add_child(_station)
	_station.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0.04))
	_station.began.connect(_begin_turning)
	_station.finished.connect(func() -> void: _time = -1.0)
	_station.pressed.connect(_on_pressed)


## Gas brackets that burn downward.
func _add_lamps() -> void:
	for spot: Array in [[Vector3(-4.92, 1.75, 0.1), PI / 2.0, true], [Vector3(4.92, 1.75, 0.6), -PI / 2.0, true], [Vector3(-2.2, 1.75, 3.67), PI, false]]:
		var bracket := (load("res://game/props/generated/haunted_house_bracket.tscn") as PackedScene).instantiate() as HauntedBracket
		bracket.name = "Bracket%d" % _set.get_child_count()
		bracket.position = spot[0]
		bracket.rotation.y = spot[1]
		bracket.shines = spot[2]
		bracket.energy = 0.9
		_set.add_child(bracket)
	for i: int in 6:
		var way := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.38
		HauntedFlame.add_to(_set, Vector3(-0.7, TALL - 0.605, 0.9) + way, 1.0, 0.8 if i == 0 else 0.0, 5.0)


func _add_tea() -> void:
	_pot = pivot(TABLE + Vector3(0.02, 0, 0.12), _set)
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.09, 0.05), Vector2(0.092, 0.08), Vector2(0.06, 0.125), Vector2(0.045, 0.13), Vector2(0.045, 0.135), Vector2(0.02, 0.15), Vector2(0, 0.152)], Vector3.ZERO, "hotel_china", _pot)
	ball(0.012, Vector3(0, 0.16, 0), "hotel_china", _pot)
	tube([Vector3(0.08, 0.05, 0), Vector3(0.13, 0.08, 0), Vector3(0.15, 0.13, 0)], 0.011, "hotel_china", _pot)
	tube([Vector3(-0.085, 0.09, 0), Vector3(-0.14, 0.1, 0), Vector3(-0.13, 0.04, 0), Vector3(-0.085, 0.035, 0)], 0.007, "hotel_china", _pot)
	var cup := TABLE + Vector3(0.33, 0.005, 0)
	_tea = cylinder(0.033, 0.003, cup + Vector3(0, 0.042, 0), "#5a2c10 r0.1", _set)
	_tea.visible = false
	_stream = cylinder(0.004, 0.2, cup + Vector3(0, 0.14, 0), "#8a4a1c r0.1 a0.85", _set)
	_stream.visible = false
	handle("Pour the tea", Vector3(0.3, 0.22, 0.24), Vector3(0, 0.09, 0), _pour, _pot)


func _pour(_player: Player) -> void:
	if _pouring:
		return
	if _tea.visible:
		_tea.visible = false
		sound("greenhouse_sip", _set.transform * TABLE, -6.0)
		Captions.say(self, "It tastes of bergamot and vertigo." if is_over else "It is easier than it looks, and then it is not.")
		return
	_pouring = true
	var tween := create_tween()
	tween.tween_property(_pot, "position", TABLE + Vector3(0.14, 0.14, 0), 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pot, "rotation:z", -0.75, 0.4)
	tween.tween_callback(func() -> void:
		_stream.visible = true
		sound("greenhouse_tea_pour", _set.transform * TABLE, -6.0))
	tween.tween_interval(1.5)
	tween.tween_callback(func() -> void:
		_stream.visible = false
		_tea.visible = true
		if not is_over:
			Captions.say(self, "Up it goes."))
	tween.tween_property(_pot, "rotation:z", 0.0, 0.3)
	tween.tween_property(_pot, "position", TABLE + Vector3(0.02, 0, 0.12), 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _pouring = false)


## A jar of them beside the chair. They fall with the furniture.
func _add_marbles() -> void:
	handle("Let a marble go", Vector3(0.18, 0.2, 0.18), Vector3(0.52, 0.09, 0.1), func(_player: Player) -> void: drop_marble(), _chair)
	for i: int in MARBLES:
		var marble := ball(0.013, Vector3.ZERO, ["#7a1f2a r0.1", "#1f4a7a r0.1", "#2a7a4a r0.1", "#c8a24a r0.1"][i % 4], _set)
		marble.visible = false
		_marbles.append(marble)


func drop_marble() -> void:
	var marble := _marbles[_next % MARBLES]
	_next += 1
	marble.visible = true
	var from := _chair.transform * Vector3(0.52, 0.2, 0.1)
	marble.position = from
	var angle := randf() * TAU
	var first := Vector3(from.x + cos(angle) * 0.5, 0.013, from.z + sin(angle) * 0.4)
	var last := Vector3(clampf(from.x + cos(angle) * randf_range(1.2, 2.6), -3.8, 3.6), 0.013, clampf(from.z + sin(angle) * randf_range(1.0, 2.2), -3.0, 3.2))
	var tween := create_tween()
	tween.tween_property(marble, "position:y", 0.013, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: sound("hotel_clink", _set.transform * marble.position, -8.0, 1.5))
	tween.tween_property(marble, "position", first + Vector3.UP * 0.22, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(marble, "position:y", 0.013, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: sound("hotel_clink", _set.transform * marble.position, -14.0, 1.6))
	tween.tween_property(marble, "position", last, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
