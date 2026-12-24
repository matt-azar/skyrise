class_name HauntedDirector
extends Node3D
## What the house does by itself: now and then a step overhead, a door, a breath,
## a figure at the end of a room. It lives in floors/haunted_house/floor.tscn.
##
## Things happen 40 to 120 seconds apart and never the same way twice running.
## Sudden ones wait while the house is asked to be quiet, and after the wake only
## kind ones are left. It also plays the air of each part of the house, and marks
## a spirit coming to rest.

signal happened(what: String)

const SHORTEST := 40.0
const LONGEST := 120.0
const EYES := Vector3(0, 1.62, 0)
## Sounds of the air, and how loud they are.
const AIRS: Dictionary[String, float] = {"loop_haunted_shaft": -17.0, "loop_haunted_still": -19.0, "loop_haunted_cellar": -19.0, "loop_haunted_rafters": -20.0}
const AIR_SPEED := 0.8
## Where each spirit's whisper sends you.
const WHISPERS: Dictionary[String, String] = {"josiah": "chapel", "adelaide": "bedroom", "ambrose": "laboratory", "tansy": "kitchen", "pip": "nursery", "odile": "music", "finch": "studio"}
const PIANO := Vector3(-16, 1.2, 9) ## In the music room, from its storey's floor.

## What can happen. "sudden" asks HauntedHouse.is_restless, "far" may happen while
## the player is busy with something, and "after" says if it can follow the wake:
## "no", "too" or "only".
var events: Dictionary[String, Dictionary] = {
	"steps": {"do": _steps_overhead, "weight": 3.0, "sudden": true, "far": true, "after": "no"},
	"door": {"do": _door_moves, "weight": 3.0, "sudden": true, "far": false, "after": "no"},
	"passing": {"do": _somebody_passes, "weight": 3.0, "sudden": false, "far": false, "after": "no"},
	"breath": {"do": _breath, "weight": 1.5, "sudden": true, "far": false, "after": "no"},
	"whisper": {"do": _whisper, "weight": 2.0, "sudden": false, "far": false, "after": "no"},
	"piano": {"do": _piano, "weight": 2.0, "sudden": false, "far": true, "after": "too"},
	"ball": {"do": _ball, "weight": 1.2, "sudden": true, "far": false, "after": "no"},
	"figure": {"do": _figure, "weight": 2.5, "sudden": true, "far": false, "after": "no"},
	"groan": {"do": _groan, "weight": 2.0, "sudden": false, "far": true, "after": "no"},
	"laugh": {"do": _laugh, "weight": 1.0, "sudden": false, "far": true, "after": "too"},
	"hum": {"do": _hum, "weight": 2.5, "sudden": false, "far": true, "after": "only"},
	"warmth": {"do": _warmth, "weight": 2.0, "sudden": false, "far": true, "after": "only"},
	"greeting": {"do": _greeting, "weight": 2.5, "sudden": false, "far": false, "after": "only"},
	"held_door": {"do": _held_door, "weight": 2.0, "sudden": false, "far": false, "after": "only"},
	"good_night": {"do": _good_night, "weight": 0.7, "sudden": false, "far": false, "after": "only"},
}
## The last things that happened, newest last.
var lately: Array[String] = []

var _house: HauntedHouse
var _wait: Timer
var _airs: Dictionary[String, AudioStreamPlayer] = {}
var _doorways: Array[Vector3] = [] # In the floor's space.
var _outward: Array[Vector3] = [] # Square to the wall of each doorway.
var _doors: Array[Door] = []


func _ready() -> void:
	_house = HauntedHouse.of(self)
	if _house == null: # Out of order, or out of its house.
		return
	_house.news.connect(_on_news)
	Sounds.set_up()
	for id: String in AIRS:
		var speaker := AudioStreamPlayer.new()
		speaker.stream = Sounds.stream(id)
		speaker.bus = Sounds.ROOM_BUS
		speaker.volume_linear = 0.0
		add_child(speaker)
		_airs[id] = speaker
	_find_doorways()
	_wait = Timer.new()
	_wait.one_shot = true
	_wait.timeout.connect(_on_wait_over)
	add_child(_wait)
	_wait.start(randf_range(SHORTEST, LONGEST) + SHORTEST) # Let them take their coat off.


func _process(delta: float) -> void:
	var air := _air_of(_house.player_place())
	for id: String in _airs:
		var speaker := _airs[id]
		var wanted := db_to_linear(AIRS[id]) if id == air else 0.0
		speaker.volume_linear = move_toward(speaker.volume_linear, wanted, delta * AIR_SPEED * db_to_linear(AIRS[id]))
		if speaker.playing and speaker.volume_linear < 0.0005 and wanted == 0.0:
			speaker.stop()
		elif not speaker.playing and wanted > 0.0:
			speaker.play(randf() * speaker.stream.get_length())


## The loop for a room, or "" in the elevator.
func _air_of(place: String) -> String:
	if place.is_empty():
		return ""
	if place in ["yard", "scaffold"]:
		return "loop_haunted_shaft"
	if place in ["cellar", "laboratory", "cold_room", "cellar_west", "cellar_east", "crypt", "furnace", "coal", "catacombs", "wine"]:
		return "loop_haunted_cellar"
	if place in ["attic", "attic_east", "studio", "belfry", "theater"]:
		return "loop_haunted_rafters"
	return "loop_haunted_still"


# --- Choosing


func _on_wait_over() -> void:
	_wait.start(randf_range(SHORTEST, LONGEST) if happen() else 12.0)


## Makes one thing happen, if anything can. Returns whether it did.
func happen() -> bool:
	var player := _house.player()
	if player == null or _house.player_place().is_empty() or HauntedWake.is_on(self):
		return false
	var left: Array[String] = []
	left.assign(events.keys().filter(may))
	while not left.is_empty():
		var id := _pick(left)
		left.erase(id)
		if play(id):
			return true
	return false


## True if this may happen now, for all the house allows.
func may(id: String) -> bool:
	var event := events[id]
	if id in lately.slice(-2):
		return false
	if event.after == ("no" if _house.is_at_peace() else "only"):
		return false
	if event.sudden and not _house.is_restless():
		return false
	return event.far or _house.player().station == null


## Does it now, whatever the hour. Returns false if there is no good place for it.
func play(id: String) -> bool:
	if not (events[id].do as Callable).call():
		return false
	lately.append(id)
	if lately.size() > 4:
		lately.pop_front()
	happened.emit(id)
	return true


func _pick(from: Array[String]) -> String:
	var total := 0.0
	for id: String in from:
		total += events[id].weight
	var at := randf() * total
	for id: String in from:
		at -= events[id].weight
		if at <= 0.0:
			return id
	return from[-1]


# --- What can happen


## Somebody walks the floor above, and stops over your head.
func _steps_overhead() -> bool:
	if _house.player_place() in ["yard", "hall"]: # Open above.
		return false
	var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var count := randi_range(8, 11)
	var steps := create_tween()
	for i: int in count:
		var last := i == count - 1
		steps.tween_callback(func() -> void:
			var from := way * (count - 1 - i) * 0.68 + Vector3.UP * 3.1
			_sound("haunted_step_%d" % (i % 4), _player_at() + from, -3.0, randf_range(0.93, 1.05)))
		steps.tween_interval(0.62 if not last else 1.1)
	steps.tween_callback(func() -> void: _sound("haunted_groan_1", _player_at() + Vector3.UP * 3.0, -13.0))
	return true


## A door near you opens or closes while you look the other way.
func _door_moves() -> bool:
	var found: Array[Door] = []
	for door: Door in _doors:
		var away := _house.distance(door.global_position)
		if is_instance_valid(door) and away > 2.0 and away < 11.0 and _same_storey(door.global_position) \
				and not _house.is_watched(door.global_position + Vector3.UP):
			found.append(door)
	if found.is_empty():
		return false
	var door := found.pick_random() as Door
	if door.is_open:
		door.close()
	else:
		door.open(_player_at())
	return true


## Every flame dips in turn along a line through the room.
func _somebody_passes() -> bool:
	var near := get_tree().get_nodes_in_group(HauntedHouse.FLAMES).filter(func(flame: Node) -> bool:
		return (flame as HauntedFlame).lit and _house.distance((flame as Node3D).global_position) < 8.0 and _same_storey((flame as Node3D).global_position))
	if near.size() < 2:
		return false
	var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var middle := _player_at() + Vector3.UP * 1.6
	var walk := create_tween()
	for i: int in 9:
		walk.tween_callback(func() -> void: _house.gutter(middle + way * (i - 4) * 1.5, 1.9, 1.6))
		walk.tween_interval(0.3)
		if i == 4:
			walk.tween_callback(func() -> void: _sound("haunted_breath", middle + way * 0.8, -20.0, 0.8))
	return true


## Cold, and close behind you.
func _breath() -> bool:
	var player := _house.player()
	var behind := player.camera.global_basis.z
	_sound("haunted_breath", player.camera.global_position + Vector3(behind.x, 0.0, behind.z).normalized() * 0.5, -9.0)
	_house.gutter(player.camera.global_position, 3.0, 2.0)
	return true


## A voice names the room of somebody who still wants something.
func _whisper() -> bool:
	var restless := WHISPERS.keys().filter(func(id: String) -> bool: return not _house.is_rested(id))
	var line := "stay"
	if not restless.is_empty():
		line = WHISPERS[restless.pick_random()]
	_whispered(line)
	return true


func _whispered(line: String) -> void:
	var words: String = {"chapel": "The chapel", "bedroom": "Her bedroom", "laboratory": "The laboratory", "kitchen": "The kitchen", "nursery": "The nursery",
		"music": "The music room", "studio": "The attic", "stay": "Stay", "goodnight": "Good night"}[line]
	_sound("haunted_whisper_" + line, _player_at() + EYES + _behind() * 1.4, -7.0)
	Captions.say(self, "(whispered) %s." % words, 3.0)


## One note, or three, from the music room.
func _piano() -> bool:
	var from := to_global(PIANO + Vector3.UP * Building.lift("haunted_house", 1))
	var ear := _player_at() + EYES
	_sound("haunted_far_note_%d" % (2 if _house.is_at_peace() else randi() % 3), ear + (from - ear).limit_length(9.0), -5.0)
	return true


## Pip's ball comes down the hall stairs, if you are near enough to hear.
func _ball() -> bool:
	var top := to_global(Vector3(-2.9, Building.lift("haunted_house", 2) + 0.1, 9.3))
	if get_node_or_null(^"Ball") != null or _house.distance(top) > 16.0 or _house.is_watched(top) \
			or not _house.player_place() in ["hall", "parlor", "dining", "yard", "gallery", "mistress", "guest", "music"]:
		return false
	HauntedBall.drop(self)
	return true


## Somebody stands in a far doorway for as long as it takes to be sure of it.
func _figure() -> bool:
	return _show_ghost("stranger" if randf() < 0.2 else _somebody(), false)


## After the wake they stop to bow.
func _greeting() -> bool:
	return _show_ghost(_somebody(), true)


func _show_ghost(who: String, kindly: bool) -> bool:
	var at := _far_doorway()
	if at == Vector3.INF:
		return false
	var ghost := HauntedGhost.add_to(self, who, to_local(at))
	ghost.look_at(_player_at() * Vector3(1, 0, 1) + Vector3.UP * ghost.global_position.y, Vector3.UP, true)
	ghost.watches = true
	ghost.warmth = 0.6 if kindly else 0.0
	var visit := ghost.create_tween()
	if kindly:
		visit.tween_callback(ghost.appear.bind(1.4, 0.7))
		visit.tween_interval(1.6)
		visit.tween_callback(ghost.bow.bind(2.8))
		visit.tween_interval(2.9)
		visit.tween_callback(ghost.fade.bind(1.4))
		visit.tween_interval(1.5)
	else:
		visit.tween_callback(ghost.appear.bind(0.35, 0.65))
		visit.tween_interval(2.0)
		visit.tween_callback(ghost.fade.bind(0.5))
		visit.tween_callback(func() -> void: _house.gutter(ghost.global_position + EYES, 5.0))
		visit.tween_interval(0.6)
	visit.tween_callback(ghost.queue_free)
	return true


## The house settles. It has a good deal to settle.
func _groan() -> bool:
	_sound("haunted_groan_%d" % (randi() % 3), _player_at() + Vector3(randf_range(-5, 5), 2.8, randf_range(-5, 5)), -8.0, randf_range(0.85, 1.05))
	return true


func _laugh() -> bool:
	var ear := _player_at() + EYES
	_sound("haunted_laugh", ear + _behind().rotated(Vector3.UP, randf_range(-1.2, 1.2)) * 8.0, -10.0)
	return true


func _hum() -> bool:
	var ear := _player_at() + EYES
	_sound("haunted_hum", ear + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 7.0, -9.0)
	return true


## The lights stand up a little as you come in.
func _warmth() -> bool:
	_flare(_player_at(), 9.0, 7.0, 1.45)
	return true


## A door opens for you.
func _held_door() -> bool:
	for door: Door in _doors:
		var away := _house.distance(door.global_position)
		if not door.is_open and away > 1.6 and away < 4.5 and _same_storey(door.global_position):
			door.open(_player_at())
			return true
	return false


func _good_night() -> bool:
	_whispered("goodnight")
	return true


# --- News


func _on_news(what: StringName, about: Dictionary) -> void:
	match what:
		&"rested":
			_mark_rest(about.get("spirit", ""))
		&"knock":
			_answer(about)


## Something knocks back from inside the wall, unless asked too often.
func _answer(about: Dictionary) -> void:
	var at: Vector3 = about.get("at", _player_at() + EYES)
	var across := at + (at - _player_at()).limit_length(1.0) * 3.0
	var reply := create_tween()
	reply.tween_interval(randf_range(1.6, 2.8))
	reply.tween_callback(func() -> void: _sound("haunted_knock_three" if int(about.get("count", 3)) > 1 else "haunted_knock_one", across, -4.0, 0.9))


func _mark_rest(id: String) -> void:
	var who := HauntedHouse.spirit(id)
	if who.is_empty():
		return
	var ear := _player_at() + EYES
	_sound("haunted_rested", ear, -5.0)
	_flare(ear, 14.0, 6.0, 1.9)
	var count := _house.rested_count()
	var words := create_tween()
	words.tween_interval(1.2)
	words.tween_callback(func() -> void: Captions.say(self, "%s: \"%s\"" % [who.name.get_slice(",", 0), who.goodbye], 5.0))
	words.tween_interval(5.4)
	words.tween_callback(func() -> void:
		Captions.say(self, "All seven candles are burning in the hall." if count >= (HauntedHouse.data().spirits as Dictionary).size()
				else "In the hall, a candle lights by itself.", 4.0))


# --- Helpers


func _flare(at: Vector3, reach: float, seconds: float, height: float) -> void:
	for flame: Node in get_tree().get_nodes_in_group(HauntedHouse.FLAMES):
		if (flame as Node3D).global_position.distance_to(at) < reach:
			(flame as HauntedFlame).flare(seconds, height)


func _sound(id: String, at: Vector3, volume_db: float, pitch := 1.0) -> void:
	Sounds.play(self, id, to_local(at), volume_db, pitch)


func _player_at() -> Vector3:
	return _house.player().global_position


func _behind() -> Vector3:
	var back := _house.player().camera.global_basis.z
	return Vector3(back.x, 0, back.z).normalized()


func _same_storey(at: Vector3) -> bool:
	return absf(at.y - _player_at().y) < 2.4


## A spirit still wandering, or any of them once all are at rest.
func _somebody() -> String:
	var all := (HauntedHouse.data().spirits as Dictionary).keys()
	var awake := all.filter(func(id: String) -> bool: return not _house.is_rested(id))
	return (all if awake.is_empty() else awake).pick_random()


func _find_doorways() -> void:
	for wall: Dictionary in Building.read_json(HauntedHouse.FLOOR).walls:
		var from := Vector2(wall.from[0], wall.from[1])
		var way := (Vector2(wall.to[0], wall.to[1]) - from).normalized()
		for opening: Dictionary in wall.get("openings", []):
			if opening.kind == "window" or opening.id == "elevator":
				continue
			var at := from + way * float(opening.at)
			_doorways.append(Vector3(at.x, Building.lift("haunted_house", wall.get("storey", 0)), at.y))
			_outward.append(Vector3(-way.y, 0, way.x))
	for door: Node in get_parent().find_children("*", "Door", true, false):
		_doors.append(door as Door)


## A doorway 6 to 16 m off which the player is looking toward, or Vector3.INF.
func _far_doorway() -> Vector3:
	var good: Array[Vector3] = []
	var eye := _house.player().camera.global_position
	for i: int in _doorways.size():
		var at := to_global(_doorways[i])
		var away := (_player_at() - at) * Vector3(1, 0, 1)
		if away.length() < 6.0 or away.length() > 16.0 or absf(at.y - _player_at().y) > 1.0:
			continue
		var out := global_basis * _outward[i]
		at += out * (0.5 if out.dot(away) > 0.0 else -0.5) # On the player's side of it, clear of the frame.
		var query := PhysicsRayQueryParameters3D.create(eye, at + EYES * 0.85, 1)
		if _house.is_watched(at + EYES * 0.85) and get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			good.append(at)
	return good.pick_random() if not good.is_empty() else Vector3.INF
