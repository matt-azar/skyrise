class_name HospitalConsultingStethoscope
extends Held
## Hears what is inside or behind whatever it is held to: things other areas made with
## `Hospital.listen_to`, the room beyond a wall, the floor below, the city, the elevator,
## or the visitor's own heart. While listening, it follows where the visitor looks.

const ID := &"hospital_stethoscope"
const SOUND := "loop_hospital_consulting_heard_"
const REACH := 2.0
const NEAR := 0.45 ## Something small this near to the spot counts, though it stops no ray.
const DUCK := -16.0 ## The rest of the world while listening, in decibels.
const PRESSED := Vector3(0.05, -0.13, -0.42)
const ENOUGH := 10 ## Different things heard, for a line on the chart.

## What is behind a wall, by the room's id in data/floors/hospital.json.
const ROOMS: Dictionary[String, Array] = {
	"lobby": ["lobby", "Somebody is typing your name, and taking care over it."],
	"passage": ["hollow", "A corridor, holding its breath for someone to pass."],
	"pharmacy": ["pharmacy", "A pestle, going round and round."],
	"ward": ["ward", "Ten people asleep, taking turns."],
	"night_room": ["night", "The switchboard, saying good evening to itself."],
	"old_theater": ["theater", "Applause. From 1889, by the sound of it."],
	"surgery": ["surgery", "Somebody humming as they work. It is going well."],
	"children": ["children", "A music box, winding down and not minding."],
	"lab": ["lab", "Something bubbling that was asked not to."],
	"consulting": ["books", "Dr. Farrow, looking for something under some papers."],
	"xray": ["xray", "Sixty cycles, and a great deal of patience."],
	"film_room": ["xray", "Light boxes, humming one note between them."],
	"darkroom": ["darkroom", "A drip in the dark, keeping excellent time."],
}
## What other things sound like, by words in their names.
const THINGS: Array[Array] = [
	[["phone", "switchboard"], "line", "Very small conversations, miles of them."],
	[["bed", "couch", "bunk", "cot"], "company", "Somebody was here. The warmth has a pulse."],
	[["bear", "doll", "toy", "rabbit", "horse", "duck"], "heart", "Very small, and very sure of itself."],
	[["sink", "tap", "tub", "basin", "radiator", "pipe", "boiler", "kettle", "water"], "pipes", "Water, on its way to somebody."],
	[["book", "chart", "card", "file", "paper", "document", "shelves"], "books", "Pages. Somebody reading under their breath."],
	[["lamp", "light", "xray", "machine", "sign", "speaker"], "xray", "Electricity, waiting to be asked."],
	[["globe"], "sea", "The sea. All of them."],
	[["skeleton", "bone", "model", "head"], "hollow", "Nothing, and he is quite content with it."],
	[["chair", "stool", "bench", "seat"], "wood", "A chair, remembering people."],
	[["scale", "stand", "trolley", "cart", "steel", "tray", "rail"], "metal", "Steel, still ringing from breakfast."],
]

var is_listening := false
var hearing := "" ## The sound playing now.
var words := ""

var _player: Player
var _now: AudioStreamPlayer
var _before: AudioStreamPlayer
var _until := 0.0
var _rooms: Array = []
var _tween: Tween
var _home: Transform3D


func _init() -> void:
	super(ID, "Stethoscope", Vector3(0.18, 0.05, 0.3))
	verb = "Listen"
	on_use = _toggle
	mass = 0.2
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape(false)
	add_child(mesh)
	pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.25, 0)), Vector3(0.2, -0.27, -0.48))
	_home = pose
	set_process(false)


## The whole thing: hanging from a hook by its fork, or held by its chest piece.
static func shape(hanging: bool) -> ArrayMesh:
	var made := BowlingAssembly.new()
	var rubber := "#5a1a14 r0.6"
	var steel := "#c6c9ca r0.2 m0.85"
	var turn := Vector3(-90, 0, 0)
	if hanging: # The hook is at the origin, on the wall behind.
		for side: float in [-1.0, 1.0]:
			made.tube([Vector3(side * 0.012, -0.32, 0), Vector3(side * 0.03, -0.18, 0), Vector3(side * 0.034, -0.03, 0.004), Vector3(side * 0.045, 0.06, 0.03), Vector3(side * 0.03, 0.09, 0.07)], 0.0045, steel, 7)
			made.ball(Vector3(0.016, 0.014, 0.018), Vector3(side * 0.028, 0.093, 0.075), "#1c1a19 r0.5")
		made.box(Vector3(0.066, 0.006, 0.01), Vector3(0, 0.0, 0.004), steel)
		made.tube([Vector3(0, -0.32, 0), Vector3(0.01, -0.44, 0.004), Vector3(0.04, -0.5, 0.004), Vector3(0.075, -0.44, 0.004), Vector3(0.08, -0.3, 0.004), Vector3(0.078, -0.24, 0.006)], 0.0065, rubber, 8)
		made.cylinder(0.024, 0.012, Vector3(0.078, -0.222, 0.012), steel, Vector3(90, 0, 0), 24)
		made.cylinder(0.019, 0.014, Vector3(0.078, -0.222, 0.013), "#ece9de r0.3", Vector3(90, 0, 0), 20)
		return made.build()
	made.tube([Vector3(0, 0.02, 0.0), Vector3(0.005, 0.024, 0.09), Vector3(-0.03, 0.02, 0.18), Vector3(-0.02, -0.05, 0.27), Vector3(0.05, -0.12, 0.3)], 0.0065, rubber, 9)
	made.cylinder(0.026, 0.012, Vector3(0, 0.02, -0.028), steel, turn, 28)
	made.cylinder(0.021, 0.014, Vector3(0, 0.02, -0.0285), "#ece9de r0.3", turn, 24)
	made.lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.008, 0.02), Vector2(0.007, 0.034), Vector2(0, 0.034)], Vector3(0, 0.02, -0.022), steel, Vector3(90, 0, 0))
	return made.build()


func _toggle(player: Player) -> void:
	if is_listening:
		stop()
		return
	_player = player
	is_listening = true
	verb = "Stop listening"
	Hands.of(player).describe()
	_move(Transform3D(Basis.IDENTITY, PRESSED))
	_duck(DUCK)
	_until = 0.0
	hearing = ""
	set_process(true)


func stop() -> void:
	if not is_listening:
		return
	_quiet()
	_move(_home)
	if get_parent() is Hands:
		(get_parent() as Hands).describe()


func _quiet() -> void:
	is_listening = false
	hearing = ""
	words = ""
	set_process(false)
	verb = "Listen"
	_duck(0.0)
	for player: Variant in [_now, _before]:
		if is_instance_valid(player):
			(player as AudioStreamPlayer).queue_free()
	_now = null
	_before = null


func _exit_tree() -> void:
	if is_listening:
		_quiet()
	if _tween != null:
		_tween.kill()
	pose = _home


func _process(delta: float) -> void:
	for each: Variant in [_now, _before]:
		if is_instance_valid(each):
			var player := each as AudioStreamPlayer
			player.volume_db = move_toward(player.volume_db, 0.0 if player == _now else -50.0, delta * 90.0)
	_until -= delta
	if _until > 0.0:
		return
	_until = 0.15
	if not is_instance_valid(_player) or _player.station != null:
		stop()
		return
	var found := listen()
	if String(found[0]) == hearing and String(found[1]) == words:
		return
	hearing = found[0]
	words = found[1]
	_play(hearing)
	if not hearing.is_empty():
		Sounds.play(_player, "hospital_consulting_pat", Vector3(0, 1.5, -0.3), -20.0, 1.3)
	Captions.say(self, words)
	_remember(words)


## What is at the end of the tube: a sound's whole name and the words for it.
func listen() -> Array:
	var eye := _player.camera.global_transform
	var query := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * REACH, 1 | Interactable.LAYER | Seat.SEAT_LAYER, [_player.get_rid()])
	query.collide_with_areas = true
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	var down := asin(clampf(-eye.basis.z.y, -1.0, 1.0))
	if hit.is_empty() or down < -1.22 and (hit.normal as Vector3).y > 0.7:
		if down < -0.95:
			return _heard("heart", "You. Still going.")
		var close := _listened_near(eye.origin - eye.basis.z * 1.0)
		return close if not close.is_empty() else ["", "Nothing there but air. Hold it to something."]
	var node := hit.collider as Node
	var at: Vector3 = hit.position
	var above := node
	while above != null:
		if above.is_in_group(Hospital.LISTENED):
			return _told(above)
		above = above.get_parent()
	var near := _listened_near(at)
	if not near.is_empty():
		return near
	return _by_kind(node, at, hit)


func _by_kind(node: Node, at: Vector3, hit: Dictionary) -> Array:
	var above := node
	while above != null:
		if above is Elevator:
			return _heard("shaft", "Cables, and forty floors on the way up.")
		if above is Door:
			var beyond := _room_at(at - (hit.normal as Vector3) * 0.5)
			return _heard(ROOMS[beyond][0], ROOMS[beyond][1]) if ROOMS.has(beyond) else _heard("hollow", "The other side of a door.")
		if above is Hands.Dropped:
			return _heard("hollow", "It has nothing to add.")
		above = above.get_parent()
	if _is_glass(hit):
		var outside := _room_at(at - (hit.normal as Vector3) * 0.5)
		if outside.is_empty():
			return _heard("window", "Wind, and a great many streets.")
	if node is Prop or node is Interactable or _thing_name(node) != "":
		var name_ := _thing_name(node)
		for kind: Array in THINGS:
			for word: String in kind[0]:
				if name_.contains(word):
					return _heard(kind[1], kind[2])
		var behind := _room_at(at - (hit.normal as Vector3) * 0.4)
		if absf((hit.normal as Vector3).y) < 0.3 and behind != _room_at(_player.camera.global_position) and ROOMS.has(behind):
			return _heard(ROOMS[behind][0], ROOMS[behind][1]) # A picture, with a wall behind it.
		return _heard("wood", "Wood, settling a little further into the night.")
	var way: Vector3 = hit.normal
	if way.y > 0.7:
		return _heard("fair", "Thirty-eight. A merry-go-round, a long way down.")
	if way.y < -0.7:
		return _heard("airport", "Forty. A chime, and somebody's suitcase.")
	var room := _room_at(at - way * 0.6)
	if ROOMS.has(room):
		return _heard(ROOMS[room][0], ROOMS[room][1])
	var spot := _on_floor(at - way * 0.6)
	if absf(spot.x) < 8.0 and spot.z > -5.0 and spot.z < 1.3:
		return _heard("shaft", "Cables, and forty floors on the way up.")
	return _heard("window", "Brick, and then the weather.")


static func _heard(sound: String, told: String) -> Array:
	return [SOUND + sound, told]


func _told(node: Node) -> Array:
	var sound := String(node.get_meta(&"heard", ""))
	var told := String(node.get_meta(&"heard_words", ""))
	return [sound, told if not told.is_empty() else "Something, going about its business."]


## The nearest thing that can be heard within reach of a spot.
func _listened_near(at: Vector3) -> Array:
	var best: Node = null
	var least := NEAR
	for node: Node in _player.get_tree().get_nodes_in_group(Hospital.LISTENED):
		var away := (node as Node3D).global_position.distance_to(at)
		if away < least:
			least = away
			best = node
	return _told(best) if best != null else []


## The name of the prop that a node is part of, in small letters, or "".
func _thing_name(node: Node) -> String:
	var above := node
	while above != null and above.get_parent() != null:
		if above.get_parent().name == &"Props":
			return String(above.name).to_lower()
		above = above.get_parent()
	return ""


func _is_glass(hit: Dictionary) -> bool:
	var body := hit.collider as CollisionObject3D
	var shape_ := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as Node if body != null else null
	return shape_ != null and String(shape_.name).ends_with("GlassShape")


func _on_floor(at: Vector3) -> Vector3:
	var hospital := Hospital.of(self)
	return (hospital.get_parent() as Node3D).to_local(at) if hospital != null else at


func _room_at(at: Vector3) -> String:
	if Hospital.of(self) == null:
		return ""
	if _rooms.is_empty():
		_rooms = Building.read_json(Hospital.FLOOR).rooms
	var spot := _on_floor(at)
	for room: Dictionary in _rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(spot.x, spot.z)):
			return room.id
	return ""


func _play(sound: String) -> void:
	if is_instance_valid(_before):
		_before.queue_free()
	_before = _now
	_now = null
	if sound.is_empty() or not ResourceLoader.exists(Sounds.FOLDER + sound + ".ogg"):
		return
	_now = AudioStreamPlayer.new()
	_now.stream = Sounds.stream(sound)
	_now.volume_db = -30.0
	_player.camera.add_child(_now)
	_now.play()


func _remember(line: String) -> void:
	var hospital := Hospital.of(self)
	if hospital == null or hearing.is_empty():
		return
	var all: Dictionary = hospital.memory.get("consulting_heard", {})
	if all.has(line):
		return
	all[line] = true
	hospital.memory["consulting_heard"] = all
	if all.size() == ENOUGH:
		hospital.remark("Listened to ten things. All of them were alive.")


func _duck(volume: float) -> void:
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, volume)


func _move(to: Transform3D) -> void:
	if _tween != null:
		_tween.kill()
	var from := pose
	_tween = create_tween()
	_tween.tween_method(func(done: float) -> void:
		pose = from.interpolate_with(to, done)
		basis = pose.basis, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_SINE)
