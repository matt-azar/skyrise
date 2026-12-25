class_name DinerJukeBox
extends Prop
## The Stardial in the juke room. A carriage runs along forty records standing in a row, lifts one out,
## turns it to face the room and plays it. J or K and a number choose a side, here or at any wall box.
##
## The rooms hear it differently: loud in here, through the ceiling in the dining room, faintly in the lot,
## and hardly at all in a car while a movie runs. Left alone with somebody, it chooses for itself.

signal changed
## The needle went down on a side.
signal began(side: int)

enum Doing { IDLE, FETCH, PLAY, PUT_BACK }

const GROUP := &"diner_jukebox"
const SOUND := DinerJukeRecords.SOUND
const BUS := &"DinerJuke"
const HALL := &"DinerJukeHall"
const HINT := "[J] or [K], then [1] - [0]  Choose      [W] [S]  Look      [Space]  Play      [Q]  Stop"
const MOST_QUEUED := 6
const NEAR := 15.0 # Beyond this nothing moves.
const FIRST_SONG := "one_more_song" # On when you first come in, from here:
const FIRST_FROM := 38.0

const SLOTS := 40
const PITCH := 0.0155
const RACK := Vector3(0, 0.995, -0.12)
const PLAYING_AT := Vector3(0, 1.15, 0.06)
const RADIUS := 0.0875
const LABEL := 0.044
const ARM := Vector3(-0.095, 1.06, 0.078)
const ARM_LONG := 0.105
const BOARD_LOW := Vector3(0, 0.586, 0.3820)
const BOARD_HIGH := Vector3(0, 0.866, 0.2900)
## Where the dining room and the forecourt hear it, from the floor's middle.
const HALL_SPEAKERS: Array[Vector3] = [Vector3(7.6, 3.1, 3.4), Vector3(7.6, 3.1, 10.6)]
const OUTSIDE := Vector3(1.0, 3.3, 7.0)

## Seconds of silence with somebody near before it chooses by itself.
@export var patience_seconds := Vector2(45.0, 110.0)

var doing := Doing.IDLE
var current := -1
var queue: Array[int] = []
var chosen := 0
## Something else is playing in this room, so this one is polite.
var quiet := false
## The sheet of pages every wall box shows.
var pages: Texture2D

var _station: PropStation
var _cards: DinerJukeCards
var _pages: DinerJukeCards
var _speaker: AudioStreamPlayer3D
var _others: Array[AudioStreamPlayer3D] = []
var _tubes: ShaderMaterial
var _back: ShaderMaterial
var _lamp: OmniLight3D
var _keys: Array[MeshInstance3D] = []
var _letter := -1
var _racked: MultiMesh
var _carriage: Node3D
var _record: Node3D
var _disc: Node3D
var _label: MeshInstance3D
var _lines: Array[Label3D] = []
var _clamp: Node3D
var _arm: Node3D
var _work: Tween
var _level := 0.0
var _turn := 0.0
var _mouse := 0.0
var _waited := 0.0
var _patience := 60.0
var _restored := false
var _show_on := false
var _coin_out := false


static func of(node: Node) -> DinerJukeBox:
	return node.get_tree().get_first_node_in_group(GROUP) as DinerJukeBox if node.is_inside_tree() else null


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_patience = randf_range(patience_seconds.x, patience_seconds.y)
	_make_glass()
	_make_works()
	_make_front()
	_make_speakers()
	await FloorManager.breathe(self)
	_station = station("Choose a record", HINT, Vector3(1.0, 0.95, 0.56), Vector3(0, 0.98, 0.16), Vector3(0, 1.36, 0.98), Vector3(0, 0.88, 0.16))
	_station.field_of_view = 54.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(show_cards)
	_station.finished.connect(func() -> void:
		_letter = -1
		show_cards())
	handle("Put in a dime", Vector3(0.12, 0.14, 0.1), Vector3(0.305, 0.43, 0.3), _pay)
	var watch := Timer.new()
	watch.wait_time = 0.5
	watch.autostart = true
	watch.timeout.connect(_look_around.bind(watch.wait_time))
	add_child(watch)
	set_process(false)
	show_cards()
	FloorManager.when_complete(_open)


func _open() -> void:
	var diner := Diner.of(self)
	if diner == null:
		return
	diner.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"show":
			_show_on = bool(about.get("playing", false)))
	if not _restored and doing == Doing.IDLE:
		restore({"record": DinerJukeRecords.find(FIRST_SONG), "at": FIRST_FROM, "queue": [], "chosen": 0})


# What others ask of it

## Lines up a side. It says no when the queue is full, or already has that side last.
func select(side: int) -> bool:
	if side < 0 or side >= DinerJukeRecords.all().size() or queue.size() >= MOST_QUEUED:
		return false
	if (queue.is_empty() and current == side and doing != Doing.PUT_BACK) or (not queue.is_empty() and queue.back() == side):
		return false
	queue.append(side)
	_waited = 0.0
	sound(SOUND + "accept", Vector3(0, 0.8, 0.3), -8.0)
	show_cards()
	if doing == Doing.IDLE:
		_fetch()
	return true


## Puts a side on next, in place of what is playing.
func play_now(side: int) -> void:
	if current == side and doing != Doing.PUT_BACK:
		return
	queue.erase(side)
	queue.push_front(side)
	if doing == Doing.IDLE:
		_fetch()
	else:
		reject()
	show_cards()


## Stops the record that is on, and goes on to the next one.
func reject() -> void:
	if doing != Doing.FETCH and doing != Doing.PLAY:
		return
	sound(SOUND + "reject", Vector3(0, 0.95, 0.1), -6.0)
	_put_back()


func is_playing() -> bool:
	return _speaker.playing


## Seconds into the song, as heard right now.
func position_now() -> float:
	if not _speaker.playing:
		return -1.0
	return _speaker.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


## The beat that is heard right now, or -1 without a song that keeps count.
func beat_now() -> float:
	return DinerJukeRecords.beat_at(current, position_now()) if doing == Doing.PLAY and _speaker.playing else -1.0


## Which lamp each side has, for the strips.
func lamps() -> Dictionary[int, DinerJukeCards.Lamp]:
	var found: Dictionary[int, DinerJukeCards.Lamp] = {}
	for side: int in queue:
		found[side] = DinerJukeCards.Lamp.QUEUED
	if current >= 0:
		found[current] = DinerJukeCards.Lamp.PLAYING
	return found


func capture() -> Variant:
	var waiting: Array = queue.duplicate()
	if doing == Doing.FETCH:
		waiting.push_front(current)
	return {"record": current if doing == Doing.PLAY else -1, "at": _speaker.get_playback_position() if _speaker.playing else 0.0, "queue": waiting, "chosen": chosen}


func restore(state: Variant) -> void:
	_restored = true
	var saved: Dictionary = state
	_clear()
	chosen = int(saved.get("chosen", 0))
	for side: Variant in saved.get("queue", []):
		queue.append(int(side))
	var on := int(saved.get("record", -1))
	if on >= 0:
		current = on
		doing = Doing.PLAY
		_load_record()
		_carriage.position.x = 0.0
		_carry(1.0)
		_needle_to(0.0)
		FloorManager.when_complete(_start.bind(float(saved.get("at", 0.0))))
	elif not queue.is_empty():
		_fetch()
	show_cards()


func _clear() -> void:
	if _work != null:
		_work.kill()
	_silence()
	queue.clear()
	current = -1
	doing = Doing.IDLE
	_record.hide()
	_rack(-1)
	_needle_to(1.0)


# What a record goes through

func _fetch() -> void:
	doing = Doing.FETCH
	current = queue.pop_front()
	show_cards()
	var to := _slot_x(_slot_of(current))
	var travel := 0.7 + absf(to - _carriage.position.x) * 2.6
	_work = create_tween()
	_work.tween_callback(sound.bind(SOUND + "carriage", RACK, -9.0))
	_work.tween_property(_carriage, ^"position:x", to, travel).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_work.tween_callback(func() -> void:
		_load_record()
		_carry(0.0)
		sound(SOUND + "lift", RACK, -7.0))
	_work.tween_method(_carry, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	_work.tween_property(_carriage, ^"position:x", 0.0, 0.3 + absf(to) * 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_work.tween_callback(sound.bind(SOUND + "clamp", PLAYING_AT, -7.0))
	_work.tween_property(_clamp, ^"position:z", 0.012, 0.15).from(0.05)
	_work.tween_interval(0.25)
	_work.tween_method(_needle_to, 1.0, 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	_work.tween_callback(sound.bind(SOUND + "needle", PLAYING_AT, -9.0))
	_work.tween_interval(0.9)
	_work.tween_callback(func() -> void:
		doing = Doing.PLAY
		_start(0.0))


func _start(from: float) -> void:
	var stream := Sounds.stream(SOUND + String(DinerJukeRecords.side(current).id))
	_set_volumes(1.0)
	for speaker: AudioStreamPlayer3D in _voices():
		speaker.stream = stream
		speaker.play(from)
	fact("diner_song:" + String(DinerJukeRecords.side(current).id))
	_tell({"id": DinerJukeRecords.side(current).id, "title": DinerJukeRecords.title(current)})
	show_cards()
	began.emit(current)


func _silence() -> void:
	if _speaker.playing:
		_tell({})
	for speaker: AudioStreamPlayer3D in _voices():
		speaker.stop()


func _tell(about: Dictionary) -> void:
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"song", about)


func _put_back() -> void:
	if _work != null:
		_work.kill()
	doing = Doing.PUT_BACK
	_silence()
	show_cards()
	_work = create_tween()
	_work.tween_method(_needle_to, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	if _record.visible:
		var home := _slot_x(_slot_of(current))
		_work.tween_callback(sound.bind(SOUND + "carriage", RACK, -11.0))
		_work.tween_property(_carriage, ^"position:x", home, 0.3 + absf(home - _carriage.position.x) * 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_work.tween_callback(sound.bind(SOUND + "lift", RACK, -9.0))
		_work.tween_method(_carry, 1.0, 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	_work.tween_callback(func() -> void:
		_record.hide()
		_rack(-1)
		current = -1
		doing = Doing.IDLE
		if queue.is_empty():
			show_cards()
		else:
			_fetch())


func _on_song_ended() -> void:
	if doing == Doing.PLAY:
		_tell({})
		_put_back()


func _pay(_player: Player) -> void:
	if _coin_out:
		return
	_coin_out = true
	sound(SOUND + "coin", Vector3(0.305, 0.43, 0.3), -5.0)
	await get_tree().create_timer(1.4).timeout
	_coin_out = false
	Captions.say(self, "The dime comes back. It's free play tonight.", 3.0)


# Moving parts

func _process(delta: float) -> void:
	var heard := 0.0
	if _speaker.playing:
		heard = clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(BUS), 0)) * 2.5, 0.0, 1.0)
		_needle_to(-_speaker.get_playback_position() / _speaker.stream.get_length())
	_level = lerpf(_level, heard, 1.0 - exp(-(14.0 if heard > _level else 4.0) * delta))
	_tubes.set_shader_parameter(&"level", _level)
	_back.set_shader_parameter(&"level", _level)
	_lamp.light_energy = 0.7 + _level * 0.5
	if doing == Doing.PLAY:
		_turn = fposmod(_turn + delta * TAU * 0.75, TAU)
		_disc.rotation.z = -_turn
	_set_volumes(1.0 - exp(-3.0 * delta))


## Twice a second: sleep when nobody is near, listen for the room, and count the silence.
func _look_around(since: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := player != null and player.global_position.distance_to(global_position) < NEAR
	set_process(near)
	if not near:
		_set_volumes(0.6)
	if doing != Doing.IDLE:
		_waited = 0.0
		return
	if player == null or _station.in_use() or player.global_position.distance_to(global_position) > 45.0:
		return
	_waited += since
	if _waited > _patience:
		_patience = randf_range(patience_seconds.x, patience_seconds.y)
		select(randi() % DinerJukeRecords.all().size())


## Loudness by where the player is, `how` far of the way there.
func _set_volumes(how: float) -> void:
	var aims := [2.0, -10.0, -21.0] # This room, the ceiling next door, the lot
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var root := get_parent_node_3d()
	if player != null and root != null and Diner.of(self) != null:
		var at := root.get_parent_node_3d().to_local(player.global_position) if root.name == &"Props" else player.global_position
		if at.x < 5.0:
			aims[0] = -18.0
			aims[1] = -26.0
		elif at.x > 12.4:
			aims[0] = -14.0
			aims[1] = -19.0
			aims[2] = -40.0
		elif at.z > -3.0:
			aims[0] = -7.0
			aims[2] = -40.0
		else:
			aims[1] = -24.0
			aims[2] = -40.0
	if quiet:
		aims = aims.map(func(db: float) -> float: return db - 16.0)
	elif _show_on and _in_a_car():
		aims = aims.map(func(db: float) -> float: return db - 24.0)
	var i := 0
	for speaker: AudioStreamPlayer3D in _voices():
		speaker.volume_db = lerpf(speaker.volume_db, aims[mini(i, 1) if i < _others.size() else 2], how)
		i += 1


func _in_a_car() -> bool:
	for car: Node in get_tree().get_nodes_in_group(&"diner_cars"):
		if car.has_method(&"occupied") and car.call(&"occupied"):
			return true
	return false


func _voices() -> Array[AudioStreamPlayer3D]:
	var all: Array[AudioStreamPlayer3D] = [_speaker]
	all.append_array(_others)
	return all


func _slot_x(slot: int) -> float:
	return (slot - (SLOTS - 1) / 2.0) * PITCH


func _slot_of(side: int) -> int:
	return (side / 2) * 4 + 2


## Fills the row, but for the record that is out.
func _rack(missing: int) -> void:
	for slot: int in SLOTS:
		var small := 0.0001 if slot == missing else 1.0
		_racked.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, PI / 2.0).scaled(Vector3.ONE * small), Vector3(_slot_x(slot), RACK.y, RACK.z)))


func _load_record() -> void:
	var about := DinerJukeRecords.side(current)
	_label.mesh.surface_set_material(0, Blocks.material(String(about.color) + " r0.5"))
	var words_on: Array[String] = [about.company, about.title, about.artist]
	for i: int in 3:
		_lines[i].text = words_on[i]
		_lines[i].modulate = Color(String(about.ink))
		var wide: float = _lines[i].font.get_string_size(words_on[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * _lines[i].get_meta(&"size")
		_lines[i].pixel_size = float(_lines[i].get_meta(&"size")) * minf(1.0, float(_lines[i].get_meta(&"room")) / wide)
	_record.show()
	_rack(_slot_of(current))


## Out of the row (0), up, and round to face the room (1). The flip side turns the other way.
func _carry(t: float) -> void:
	var up := smoothstep(0.0, 0.45, t)
	var out := smoothstep(0.4, 1.0, t)
	_record.position = Vector3(0, lerpf(RACK.y, PLAYING_AT.y + 0.02 * (1.0 - out), up), lerpf(RACK.z, PLAYING_AT.z, out))
	_record.rotation.y = lerpf(PI / 2.0 if current % 2 == 0 else -PI / 2.0, 0.0, out)


## 1 at rest, 0 on the first groove, and -1 on the last.
func _needle_to(out: float) -> void:
	var radius := lerpf(0.081, 0.05, -out) if out <= 0.0 else 0.081
	var to := Vector2(PLAYING_AT.x - ARM.x, PLAYING_AT.y - ARM.y)
	var bend := acos((to.length_squared() + ARM_LONG * ARM_LONG - radius * radius) / (2.0 * to.length() * ARM_LONG))
	_arm.rotation.z = to.angle() + bend + maxf(out, 0.0) * 0.75
	_arm.position.z = ARM.z + clampf(out * 4.0, 0.0, 1.0) * 0.012


# Choosing

func _on_pressed(event: InputEvent) -> void:
	var key := DinerJukeRecords.key_of(event)
	if key >= 0:
		press_key(key)
		return
	var step := 0
	if event is InputEventMouseMotion:
		_mouse += (event as InputEventMouseMotion).screen_relative.y
		if absf(_mouse) > 40.0:
			step = int(signf(_mouse))
			_mouse = 0.0
	elif event.is_action_pressed(&"left"):
		step = -10
	elif event.is_action_pressed(&"right"):
		step = 10
	elif event.is_action_pressed(&"forward") or _clicked(event, MOUSE_BUTTON_WHEEL_UP):
		step = -1
	elif event.is_action_pressed(&"back") or _clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		step = 1
	elif event.is_action_pressed(&"fire") or _clicked(event, MOUSE_BUTTON_LEFT):
		_push(chosen % 2)
		_push(2 + chosen / 2)
		select(chosen)
	elif event.is_action_pressed(&"extra"):
		reject()
	if step != 0:
		chosen = posmod(chosen + step, DinerJukeRecords.all().size())
		sound(SOUND + "flip", Vector3(0, 0.7, 0.36), -24.0, 1.4)
		show_cards()


## One of the twelve: J, K, then 1 to 0. A number plays the side of the letter pressed before it.
func press_key(key: int) -> void:
	_push(key)
	if key < 2:
		_letter = key
		_light_keys()
		return
	if _letter < 0:
		_station.say_hint("Press J or K first, then a number.")
		return
	chosen = DinerJukeRecords.index_of(_letter, key - 2)
	_letter = -1
	_light_keys()
	select(chosen)
	show_cards()


func _push(key: int) -> void:
	sound(SOUND + "key", Vector3(0, 0.55, 0.41), -7.0, randf_range(0.96, 1.04))
	var node := _keys[key]
	var home: Vector3 = node.get_meta(&"home")
	var tween := create_tween()
	tween.tween_property(node, ^"position", home - node.basis.z * 0.006, 0.05)
	tween.tween_property(node, ^"position", home, 0.16).set_delay(0.06)


func _light_keys() -> void:
	for i: int in 2:
		_keys[i].material_override = Blocks.material("#ff8f6a g1.1" if i == _letter else "#f6ecd2 r0.3")


func _clicked(event: InputEvent, button: MouseButton) -> bool:
	return event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == button


func show_cards() -> void:
	_cards.lamps = lamps()
	_cards.chosen = chosen if _station != null and _station.in_use() else -1
	_cards.refresh()
	_light_keys()
	changed.emit()


# Making it

func _make_glass() -> void:
	# The dome, a quarter of an ellipse from the front of the deck to the back.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 14
	for i: int in STEPS + 1:
		var angle := PI / 2.0 * i / STEPS
		for side: float in [-1.0, 1.0]:
			tool.set_normal(Vector3(0, sin(angle) / 0.56, cos(angle) / 0.57).normalized())
			tool.set_uv(Vector2(side, angle))
			tool.add_vertex(Vector3(side * 0.4, 0.88 + 0.56 * sin(angle), -0.27 + 0.57 * cos(angle)))
	for i: int in STEPS:
		for index: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + index)
	var glass := StandardMaterial3D.new() # Clearer than window glass, or the works look like fog.
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.9, 1.0, 1.0, 0.02)
	glass.roughness = 0.04
	glass.metallic_specular = 0.12
	tool.set_material(glass)
	part(tool.commit(), Vector3.ZERO)
	# Two tubes of light run up the front corners and back over the dome's shoulders.
	_tubes = ShaderMaterial.new()
	_tubes.shader = load("res://game/props/diner/juke_bubbles.gdshader")
	for side: float in [-1.0, 1.0]:
		var path := PackedVector3Array()
		for i: int in 5:
			path.append(Vector3(side * 0.448, lerpf(0.11, 0.86, i / 4.0), 0.262))
		for i: int in range(1, 15):
			var angle := PI / 2.0 * i / 14.0
			path.append(Vector3(side * 0.448, 0.88 + 0.535 * sin(angle), -0.27 + 0.532 * cos(angle)))
		_make_tube(path, 0.042)
	_back = ShaderMaterial.new()
	_back.shader = load("res://game/props/diner/juke_glow.gdshader")
	var card := QuadMesh.new()
	card.size = Vector2(0.8, 0.53)
	card.material = _back
	part(card, Vector3(0, 1.155, -0.255))
	var title := words("Stardial", 0.105, Vector3(0, 1.345, -0.245), Color("fff0c8"), "script")
	title.shaded = false
	title.outline_size = 10
	title.outline_modulate = Color("8c1c28")
	_lamp = lamp(Vector3(0, 1.3, 0.22), Color("ffae7a"), 0.7, 3.4)


## A tube whose UV.y counts meters along it, so bubbles know how far to rise.
func _make_tube(path: PackedVector3Array, radius: float) -> void:
	const SIDES := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_tubes)
	var along := 0.0
	for i: int in path.size():
		if i > 0:
			along += path[i].distance_to(path[i - 1])
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var outward := way.cross(Vector3.RIGHT).normalized()
		for side: int in SIDES + 1:
			var angle := TAU * side / SIDES
			var normal := outward * cos(angle) + Vector3.RIGHT * sin(angle)
			tool.set_normal(normal)
			tool.set_uv(Vector2(float(side) / SIDES, along))
			tool.add_vertex(path[i] + normal * radius)
	for i: int in path.size() - 1:
		for side: int in SIDES:
			var a := i * (SIDES + 1) + side
			var b := a + SIDES + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	part(tool.commit(), Vector3.ZERO)


func _make_works() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.22
	_racked = MultiMesh.new()
	_racked.transform_format = MultiMesh.TRANSFORM_3D
	_racked.use_colors = true
	_racked.mesh = DinerJukeDisc.mesh(paint, 18, false)
	_racked.instance_count = SLOTS
	var others: Array[Color] = [Color("2d5c8f"), Color("b7322c"), Color("d9b44a"), Color("316b4c"), Color("7a4a8c"), Color("d8d2c0")]
	for slot: int in SLOTS:
		_racked.set_instance_color(slot, Color(String(DinerJukeRecords.side(slot / 4 * 2).color)) if slot % 4 == 2 else others[(slot * 7 + slot / 3) % others.size()])
	var rack := MultiMeshInstance3D.new()
	rack.multimesh = _racked
	add_child(rack)
	# The carriage: a foot on two rails, a post beside the record, a clamp behind it and an arm in front.
	_carriage = pivot(Vector3.ZERO)
	var still := BowlingAssembly.new()
	still.rounded(Vector3(0.15, 0.03, 0.115), 0.008, Vector3(-0.045, 0.938, 0.09), "chrome")
	still.box(Vector3(0.11, 0.006, 0.08), Vector3(-0.045, 0.955, 0.09), "#b3202a r0.3")
	still.cylinder(0.012, 0.3, Vector3(-0.106, 1.08, 0.045), "chrome")
	still.ball(Vector3.ONE * 0.03, Vector3(-0.106, 1.235, 0.045), "#c9a04a r0.3 m1")
	still.tube([Vector3(-0.106, 1.15, 0.045), Vector3(-0.05, 1.15, 0.036), Vector3(0, 1.15, 0.036)], 0.006, "chrome")
	still.cylinder(0.022, 0.014, Vector3(0, 1.15, 0.046), "#c9a04a r0.3 m1", Vector3(90, 0, 0))
	still.cylinder(0.016, 0.04, Vector3(-0.045, 0.975, 0.115), "#3a3a40 r0.35 m1", Vector3(0, 0, 90))
	still.cylinder(0.011, 0.034, ARM, "chrome", Vector3(90, 0, 0))
	still.box(Vector3(0.016, 0.1, 0.016), Vector3(ARM.x, 1.01, 0.07), "chrome")
	part(still.build(), Vector3.ZERO, _carriage)
	# The record that is out.
	_record = pivot(RACK, _carriage)
	_disc = pivot(Vector3.ZERO, _record)
	part(DinerJukeDisc.mesh(paint, 40, true), Vector3.ZERO, _disc)
	_label = part(DinerJukeDisc.label(LABEL, 0.0024), Vector3.ZERO, _disc)
	for i: int in 3:
		var line := words("", 0.0001, Vector3(0, [0.029, 0.0175, -0.024][i], 0.0028), Color.WHITE, ["script", "bold", "typed"][i], _disc)
		line.set_meta(&"size", [0.013, 0.0085, 0.007][i] / 64.0)
		line.set_meta(&"room", [0.05, 0.064, 0.058][i])
		_lines.append(line)
	_record.hide()
	_clamp = pivot(PLAYING_AT + Vector3(0, 0, 0.012), _carriage)
	_clamp.position = Vector3(0, PLAYING_AT.y, 0.012)
	var cap := BowlingAssembly.new()
	cap.cylinder(0.0178, 0.012, Vector3(0, 0, PLAYING_AT.z - 0.008), "chrome", Vector3(90, 0, 0))
	cap.cylinder(0.007, 0.016, Vector3(0, 0, PLAYING_AT.z - 0.005), "#b3202a r0.3", Vector3(90, 0, 0))
	part(cap.build(), Vector3.ZERO, _clamp)
	_arm = pivot(ARM, _carriage)
	var tone := BowlingAssembly.new()
	tone.tube([Vector3(-0.022, 0, 0.012), Vector3(0.04, 0, 0.012), Vector3(ARM_LONG - 0.01, 0, 0.006)], 0.0032, "#e8e8ea r0.2 m1")
	tone.rounded(Vector3(0.026, 0.013, 0.009), 0.003, Vector3(ARM_LONG - 0.006, 0, 0.0035), "#f0e2c0 r0.4")
	tone.cylinder(0.008, 0.014, Vector3(-0.024, 0, 0.012), "#3a3a40 r0.35 m1", Vector3(0, 0, 90))
	part(tone.build(), Vector3.ZERO, _arm)
	_needle_to(1.0)
	_rack(-1)


func _make_front() -> void:
	_cards = DinerJukeCards.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.756, 0.293)
	sheet.material = _cards.lit(_cards.texture(self, Vector2i(1600, 620)))
	var up := (BOARD_HIGH - BOARD_LOW).normalized()
	var board := part(sheet, Vector3.ZERO)
	board.basis = Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
	board.position = (BOARD_LOW + BOARD_HIGH) / 2.0 + board.basis.z * 0.003
	_pages = DinerJukeCards.new()
	_pages.columns = 6
	_pages.rows = 2
	_pages.margin = 0.07
	pages = _pages.texture(self, Vector2i(2304, 400))
	# Twelve keys on a chrome shelf.
	var slope := Vector3(0, 0.058, -0.044).normalized()
	var basis := Basis(Vector3.RIGHT, slope, Vector3.RIGHT.cross(slope))
	for i: int in 12:
		var x := (i - 5.5) * 0.058 + (-0.01 if i < 2 else 0.01)
		var key := part(Blocks.rounded_mesh(Vector3(0.046, 0.044, 0.014), 0.005, "#f6ecd2 r0.3" if i < 2 else "#b3202a r0.25"), Vector3.ZERO)
		key.visibility_range_end = 9.0
		key.basis = basis
		key.position = Vector3(x, 0.551, 0.412) + basis.z * 0.006
		key.set_meta(&"home", key.position)
		var letter := words((DinerJukeRecords.LETTERS + DinerJukeRecords.NUMBERS)[i], 0.031, Vector3(0, 0, 0.0077), Color("23201f") if i < 2 else Color("fff3d6"), "bold", key)
		letter.visibility_range_end = 6.0
		_keys.append(key)
	var free := words("FREE PLAY\nTONIGHT", 0.0125, Vector3(0.305, 0.4, 0.2965), Color("b3202a"), "bold")
	free.visibility_range_end = 6.0
	free.position.y = 0.415
	words("10¢", 0.026, Vector3(0.29, 0.455, 0.2965), Color("23201f"), "bold").visibility_range_end = 6.0
	words("Stardial", 0.075, Vector3(-0.21, 0.165, 0.2935), Color("f6ecd2"), "script").visibility_range_end = 10.0


func _make_speakers() -> void:
	Sounds.set_up()
	for bus: StringName in [BUS, HALL]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var at := AudioServer.bus_count - 1
			AudioServer.set_bus_name(at, bus)
			AudioServer.set_bus_send(at, Sounds.ROOM_BUS)
			if bus == HALL: # Small paper cones in a ceiling
				var low := AudioEffectHighPassFilter.new()
				low.cutoff_hz = 260.0
				var high := AudioEffectLowPassFilter.new()
				high.cutoff_hz = 3800.0
				AudioServer.add_bus_effect(at, low)
				AudioServer.add_bus_effect(at, high)
	_speaker = _voice(BUS, Vector3(0, 0.4, 0.35), 5.0, 34.0, self)
	_speaker.finished.connect(_on_song_ended)
	if get_parent().name == &"Props":
		for at: Vector3 in HALL_SPEAKERS:
			_others.append(_voice(HALL, to_local(at), 4.0, 16.0, self))
		_others.append(_voice(HALL, to_local(OUTSIDE), 8.0, 24.0, self))


func _voice(bus: StringName, at: Vector3, near: float, far: float, parent: Node3D) -> AudioStreamPlayer3D:
	var made := AudioStreamPlayer3D.new()
	made.bus = bus
	made.position = at
	made.unit_size = near
	made.max_distance = far
	made.attenuation_filter_cutoff_hz = 5000.0
	made.attenuation_filter_db = -14.0
	parent.add_child(made)
	return made
