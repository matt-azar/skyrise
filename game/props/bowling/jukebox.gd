class_name Jukebox
extends Prop
## The Starliner in the lounge. It fetches a record from its carousel, lays it on
## the turntable and plays it. Records can be lined up from here or from the wall
## boxes in the booths. Left alone with somebody long enough, it chooses.

signal changed

enum Doing { IDLE, FETCH, PLAY, PUT_BACK }

const GROUP := &"bowling_jukebox"
const SOUND := "bowling_music_"
const BUS := &"Jukebox"
const MOST_QUEUED := 6
const HINT := "[W] [A] [S] [D]  Choose      [Space]  Play      [Q]  Stop"
const NEAR := 16.0 # Beyond this nothing moves.

const SLOTS := 24
const CAROUSEL := Vector3(-0.16, 1.04, -0.1)
const PICKED := Vector3(-0.045, 1.04, -0.1) # The middle of the record in front of the arm.
const PLATTER := Vector3(0.235, 0.982, 0.0)
const ARM := Vector3(0.095, 0.982, -0.05)
const NEEDLE := Vector3(0.322, 1.0, -0.13)
const RECORD_RADIUS := 0.0875
const BOARD := Vector2(0.68, 0.284)

## Seconds with nothing playing and the player close before it chooses by itself.
@export var patience_seconds := Vector2(420.0, 900.0)

var doing := Doing.IDLE
var current := -1
var queue: Array[int] = []
var chosen := 0

var _station: PropStation
var _cards: JukeboxCards
var _speaker: AudioStreamPlayer3D
var _bubbles: ShaderMaterial
var _lamp: OmniLight3D
var _sign: Label3D
var _carousel: Node3D
var _racked: MultiMesh
var _record: Node3D
var _disc: Node3D
var _label: MeshInstance3D
var _arm: Node3D
var _needle: Node3D
var _work: Tween
var _level := 0.0
var _turn := 0.0
var _mouse := Vector2.ZERO
var _waited := 0.0
var _patience := 600.0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_patience = randf_range(patience_seconds.x, patience_seconds.y)
	_make_tubes()
	_make_works()
	_make_board()
	_make_speaker()
	_station = station("Choose a record", HINT, Vector3(0.95, 1.45, 0.5), Vector3(0, 0.73, 0.14),
			Vector3(0, 1.22, 1.02), Vector3(0, 0.93, 0.2))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show_cards)
	_station.finished.connect(_show_cards)
	var watch := Timer.new()
	watch.wait_time = 0.5
	watch.autostart = true
	watch.timeout.connect(_look_around.bind(watch.wait_time))
	add_child(watch)
	set_process(false)
	_show_cards()


## Lines up a record. It says no when the queue is full or already holds it last.
func select(record: int) -> bool:
	if record < 0 or record >= JukeboxCards.records().size() or queue.size() >= MOST_QUEUED:
		return false
	if (queue.is_empty() and current == record and doing != Doing.PUT_BACK) or (not queue.is_empty() and queue.back() == record):
		return false
	queue.append(record)
	_waited = 0.0
	_show_cards()
	if doing == Doing.IDLE:
		_fetch()
	return true


## Stops the record that is on, and goes on to the next one.
func reject() -> void:
	if doing != Doing.FETCH and doing != Doing.PLAY:
		return
	sound(SOUND + "reject", Vector3(0, 0.9, 0.1), -6.0)
	_put_back()


func is_playing() -> bool:
	return _speaker.playing


func title(record: int) -> String:
	return JukeboxCards.records()[record].title


func capture() -> Variant:
	var waiting: Array = queue.duplicate()
	if doing == Doing.FETCH:
		waiting.push_front(current)
	return {"record": current if doing == Doing.PLAY else -1, "at": _speaker.get_playback_position() if _speaker.playing else 0.0,
			"queue": waiting, "chosen": chosen}


func restore(state: Variant) -> void:
	var saved: Dictionary = state
	_clear()
	chosen = int(saved.get("chosen", 0))
	for record: Variant in saved.get("queue", []):
		queue.append(int(record))
	var record := int(saved.get("record", -1))
	if record >= 0:
		current = record
		doing = Doing.PLAY
		_load_record(record)
		_carousel.rotation.y = -_angle_of(record)
		_carry(1.0)
		_needle_to(0.0, 0.0)
		FloorManager.when_complete(_start.bind(float(saved.get("at", 0.0))))
	elif not queue.is_empty():
		_fetch()
	_show_cards()


func _clear() -> void:
	if _work != null:
		_work.kill()
	_speaker.stop()
	queue.clear()
	current = -1
	doing = Doing.IDLE
	_record.hide()
	_rack(-1)
	_needle_to(1.0, 1.0)


# What a record goes through

func _fetch() -> void:
	doing = Doing.FETCH
	current = queue.pop_front()
	_show_cards()
	var from := _carousel.rotation.y
	var to := from + fposmod(-_angle_of(current) - from, TAU) + (TAU if fposmod(-_angle_of(current) - from, TAU) < 1.0 else 0.0)
	_work = create_tween()
	_work.tween_callback(sound.bind(SOUND + "carousel", CAROUSEL, -9.0))
	_work.tween_property(_carousel, ^"rotation:y", to, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_work.tween_callback(func() -> void:
		_load_record(current)
		_carry(0.0)
		sound(SOUND + "arm", ARM, -10.0))
	_work.tween_method(_carry, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	_work.tween_interval(0.35)
	_work.tween_method(func(t: float) -> void: _needle_to(1.0 - t, 1.0), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	_work.tween_method(func(t: float) -> void: _needle_to(0.0, 1.0 - t), 0.0, 1.0, 0.35)
	_work.tween_callback(sound.bind(SOUND + "needle", PLATTER, -9.0))
	_work.tween_interval(1.5)
	_work.tween_callback(func() -> void:
		doing = Doing.PLAY
		_start(0.0))


func _start(from: float) -> void:
	_speaker.stream = Sounds.stream(SOUND + String(JukeboxCards.records()[current].id))
	_speaker.play(from)
	fact("bowling_jukebox:" + String(JukeboxCards.records()[current].id))
	_show_cards()


func _put_back() -> void:
	if _work != null:
		_work.kill()
	doing = Doing.PUT_BACK
	_speaker.stop()
	_show_cards()
	_work = create_tween()
	_work.tween_method(func(t: float) -> void: _needle_to(t, 1.0), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	if _record.visible:
		_work.tween_callback(sound.bind(SOUND + "arm", ARM, -12.0))
		_work.tween_method(_carry, 1.0, 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	_work.tween_callback(func() -> void:
		_record.hide()
		_rack(-1)
		current = -1
		doing = Doing.IDLE
		if queue.is_empty():
			_show_cards()
		else:
			_fetch())


func _on_song_ended() -> void:
	if doing == Doing.PLAY:
		_put_back()


# Moving parts

func _process(delta: float) -> void:
	var heard := 0.0
	if _speaker.playing:
		heard = clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(BUS), 0)) * 2.5, 0.0, 1.0)
		_needle_to(-_speaker.get_playback_position() / _speaker.stream.get_length(), 0.0)
	_level = lerpf(_level, heard, 1.0 - exp(-(14.0 if heard > _level else 4.0) * delta))
	_bubbles.set_shader_parameter(&"level", _level)
	_lamp.light_energy = 0.75 + _level * 0.55
	if doing == Doing.PLAY or (doing == Doing.FETCH and _record.visible):
		_turn += delta * TAU * 0.75
		_disc.rotation.z = -_turn


## Twice a second: sleep when nobody is near, and count the time alone together.
func _look_around(since: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := player != null and player.global_position.distance_to(global_position) < NEAR
	set_process(near)
	if doing != Doing.IDLE or not near or _station.in_use() or absf(player.global_position.y - global_position.y) > 2.0:
		_waited = 0.0 if doing != Doing.IDLE else _waited
		return
	_waited += since
	if _waited > _patience:
		_patience = randf_range(patience_seconds.x, patience_seconds.y)
		select(JukeboxCards.records().size() - 1 if randf() < 0.3 else randi() % JukeboxCards.records().size())


static func _angle_of(record: int) -> float:
	return TAU * _slot_of(record) / SLOTS


static func _slot_of(record: int) -> int:
	return floori(record * float(SLOTS) / JukeboxCards.records().size())


## Fills the carousel, but for the record that is out.
func _rack(missing: int) -> void:
	for slot: int in SLOTS:
		var away := missing >= 0 and _slot_of(missing) == slot
		# Turning by the same angle the other way brings a slot round to the arm.
		var stand := Transform3D(Basis(Vector3.UP, TAU * slot / SLOTS), Vector3.ZERO) * Transform3D(Basis.IDENTITY, PICKED - CAROUSEL)
		_racked.set_instance_transform(slot, stand.scaled_local(Vector3.ONE * (0.0001 if away else 1.0)))


func _load_record(record: int) -> void:
	_label.mesh.surface_set_material(0, Blocks.material(String(JukeboxCards.records()[record].label) + " r0.5"))
	_record.show()
	_rack(record)


## The arm swings a record from the carousel (0) over onto the turntable (1).
func _carry(t: float) -> void:
	var angle := lerpf(atan2(PICKED.y - ARM.y, PICKED.x - ARM.x), 0.0, t)
	var reach := lerpf(Vector2(PICKED.x - ARM.x, PICKED.y - ARM.y).length(), PLATTER.x - ARM.x, t)
	_record.position = Vector3(ARM.x + cos(angle) * reach, ARM.y + sin(angle) * reach, lerpf(PICKED.z, PLATTER.z, t))
	var tilt := -PI / 2.0 * smoothstep(0.25, 0.9, t)
	_record.rotation.x = tilt
	# The arm holds the rim. On the turntable it lets go and stands back up.
	var holding := t < 1.0
	_arm.basis = Basis(Vector3.BACK, angle - PI / 2.0 if holding else 0.0) * Basis(Vector3.UP, tilt if holding else 0.0)
	_arm.position.z = lerpf(PICKED.z, PLATTER.z, t) - 0.012


## `out` is 1 at rest, 0 on the first groove and -1 on the last. `up` lifts it.
func _needle_to(out: float, up: float) -> void:
	var radius := lerpf(0.08, 0.118, out) if out > 0.0 else lerpf(0.08, 0.044, -out)
	var flat := Vector2(PLATTER.x - NEEDLE.x, PLATTER.z - NEEDLE.z)
	_needle.rotation = Vector3(-0.09 * up, atan2(flat.x, flat.y) + 2.0 * asin(radius / (2.0 * flat.length())), 0)


# Choosing

func _on_pressed(event: InputEvent) -> void:
	var step := Vector2i.ZERO
	if event is InputEventMouseMotion:
		_mouse += (event as InputEventMouseMotion).screen_relative
		if absf(_mouse.y) > 45.0:
			step.y = int(signf(_mouse.y))
			_mouse = Vector2.ZERO
		elif absf(_mouse.x) > 130.0:
			step.x = int(signf(_mouse.x))
			_mouse = Vector2.ZERO
	elif event.is_action_pressed(&"left"):
		step.x = -1
	elif event.is_action_pressed(&"right"):
		step.x = 1
	elif event.is_action_pressed(&"forward") or clicked(event, MOUSE_BUTTON_WHEEL_UP):
		step.y = -1
	elif event.is_action_pressed(&"back") or clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		step.y = 1
	elif event.is_action_pressed(&"fire") or clicked(event, MOUSE_BUTTON_LEFT):
		sound(SOUND + "select", Vector3(0, 0.76, 0.28), -8.0)
		select(chosen)
	elif event.is_action_pressed(&"extra"):
		reject()
	if step != Vector2i.ZERO:
		var count := JukeboxCards.records().size()
		chosen = posmod(chosen + step.y, count) if step.x == 0 else mini(chosen % 7 + (0 if chosen >= 7 else 7), count - 1)
		sound(SOUND + "flip", Vector3(0, 0.76, 0.28), -22.0, 1.3)
		_show_cards()


static func clicked(event: InputEvent, button: MouseButton) -> bool:
	return event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == button


## Which lamp each record has, for the board here and the wall boxes.
func lamps() -> Dictionary[int, JukeboxCards.Lamp]:
	var found: Dictionary[int, JukeboxCards.Lamp] = {}
	for record: int in queue:
		found[record] = JukeboxCards.Lamp.QUEUED
	if current >= 0:
		found[current] = JukeboxCards.Lamp.PLAYING
	return found


func _show_cards() -> void:
	_cards.lamps = lamps()
	if _station != null and _station.in_use():
		if not _cards.lamps.has(chosen):
			_cards.lamps[chosen] = JukeboxCards.Lamp.SELECTED
		_cards.marked = chosen
	else:
		_cards.marked = -1
	_cards.notice = "Make your selection" if current < 0 else "Now playing: " + title(current)
	if not queue.is_empty():
		_cards.notice += "  +%d" % queue.size()
	_cards.refresh()
	changed.emit()


# Making it

func _make_tubes() -> void:
	_bubbles = ShaderMaterial.new()
	_bubbles.shader = load("res://game/props/bowling/jukebox_bubbles.gdshader")
	for side: float in [-1.0, 1.0]:
		var path := PackedVector3Array()
		for i: int in 9:
			path.append(Vector3(side * 0.42, lerpf(0.15, 1.02, i / 8.0), 0.215))
		for i: int in range(1, 15):
			var angle := PI / 2.0 * i / 14.0
			path.append(Vector3(side * cos(angle) * 0.42, 1.02 + sin(angle) * 0.42, 0.215))
		_make_tube(path, 0.034)
		# Chrome caps where the tubes start and bands along them.
		cylinder(0.041, 0.05, Vector3(side * 0.42, 0.145, 0.215), "chrome")
		for y: float in [0.6, 1.02]:
			cylinder(0.038, 0.022, Vector3(side * 0.42, y, 0.215), "chrome")
	var star := part(Shapes.prism(_star(0.062, 0.024), 0.05, Blocks.material("#b08a3c r0.28 m1")), Vector3(0, 1.44, 0.24))
	star.rotation.z = PI
	_lamp = lamp(Vector3(0, 1.3, 0.12), Color("ffa257"), 0.75, 3.4)


## A tube whose UV.y counts metres along it, so bubbles know how far to rise.
func _make_tube(path: PackedVector3Array, radius: float) -> void:
	const SIDES := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_bubbles)
	var along := 0.0
	for i: int in path.size():
		if i > 0:
			along += path[i].distance_to(path[i - 1])
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var outward := way.cross(Vector3.BACK).normalized()
		for side: int in SIDES + 1:
			var angle := TAU * side / SIDES
			var normal := outward * cos(angle) + Vector3.BACK * sin(angle)
			tool.set_normal(normal)
			tool.set_uv(Vector2(float(side) / SIDES, along))
			tool.add_vertex(path[i] + normal * radius)
	for i: int in path.size() - 1:
		for side: int in SIDES:
			var a := i * (SIDES + 1) + side
			var b := a + SIDES + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	part(tool.commit(), Vector3.ZERO)


static func _star(far: float, near: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * (far if i % 2 == 0 else near))
	return points


func _make_works() -> void:
	# The carousel.
	_carousel = pivot(CAROUSEL)
	cylinder(0.2, 0.012, Vector3(0, -0.105, 0), "#b9bdc2 r0.25 m1", _carousel)
	cylinder(0.024, 0.21, Vector3(0, -0.005, 0), "chrome", _carousel)
	cylinder(0.05, 0.014, Vector3(0, 0.1, 0), "#b08a3c r0.28 m1", _carousel)
	var black := StandardMaterial3D.new()
	black.vertex_color_use_as_albedo = true
	black.vertex_color_is_srgb = true
	black.roughness = 0.25
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_disc_into(tool, RECORD_RADIUS, 0.0015, Color("17171a"))
	_disc_into(tool, 0.034, 0.002, Color("c9b48a"))
	var single := tool.commit()
	single.surface_set_material(0, black)
	_racked = MultiMesh.new()
	_racked.transform_format = MultiMesh.TRANSFORM_3D
	_racked.mesh = single
	_racked.instance_count = SLOTS
	var rack := MultiMeshInstance3D.new()
	rack.multimesh = _racked
	_carousel.add_child(rack)
	# The turntable.
	cylinder(0.1, 0.014, PLATTER - Vector3(0, 0.0095, 0), "#8e9296 r0.3 m1")
	cylinder(0.03, 0.06, PLATTER - Vector3(0, 0.045, 0), "#2a2a2e r0.5 m1")
	# The record that is out.
	_record = pivot(PICKED)
	_disc = pivot(Vector3.ZERO, _record)
	var out_tool := SurfaceTool.new()
	out_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_disc_into(out_tool, RECORD_RADIUS, 0.0015, Color("17171a"))
	var vinyl := out_tool.commit()
	vinyl.surface_set_material(0, black)
	part(vinyl, Vector3.ZERO, _disc)
	var label_tool := SurfaceTool.new()
	label_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_disc_into(label_tool, 0.034, 0.0021, Color.WHITE)
	_label = part(label_tool.commit(), Vector3.ZERO, _disc)
	box(Vector3(0.04, 0.007, 0.0046), Vector3(0, 0.014, 0), "#efe2c6 r0.5", _disc)
	cylinder(0.004, 0.012, Vector3.ZERO, "chrome", _disc).rotation.x = PI / 2.0
	_record.hide()
	# The arm that carries it: a post, a bar and a ring that holds the rim.
	cylinder(0.016, 0.09, Vector3(ARM.x, 0.955, -0.11), "chrome")
	_arm = pivot(ARM)
	tube([Vector3.ZERO, Vector3(0, 0.052, 0)], 0.0055, "chrome", _arm)
	ball(0.012, Vector3.ZERO, "#b08a3c r0.28 m1", _arm)
	var grip: Array[Vector3] = []
	for i: int in 13:
		var angle := PI * (1.15 + 0.7 * i / 12.0)
		grip.append(Vector3(cos(angle) * 0.093, 0.146 + sin(angle) * 0.093, 0))
	tube(grip, 0.005, "chrome", _arm)
	_carry(1.0)
	# The tone arm, pointing along +Z of its pivot.
	cylinder(0.013, 0.09, NEEDLE - Vector3(0, 0.045, 0), "chrome")
	_needle = pivot(NEEDLE)
	tube([Vector3(0, 0.004, -0.03), Vector3(0, 0.004, 0.13), Vector3(0, -0.006, 0.152)], 0.0035, "#d9dcdf r0.25 m1", _needle)
	box(Vector3(0.014, 0.01, 0.026), Vector3(0, -0.006, 0.156), "#e8e0cc r0.5", _needle)
	cylinder(0.009, 0.02, Vector3(0, 0.004, -0.035), "#3a3a40 r0.4 m1", _needle).rotation.x = PI / 2.0
	_needle_to(1.0, 1.0)
	_rack(-1)


## A flat round of `thick` on each side of z = 0, facing both ways.
static func _disc_into(tool: SurfaceTool, radius: float, thick: float, color: Color) -> void:
	const SIDES := 28
	tool.set_color(color)
	for face: float in [-1.0, 1.0]:
		for i: int in SIDES:
			var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / SIDES) * radius
			var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / SIDES) * radius
			var lift := Vector3(0, 0, face * thick)
			tool.set_normal(Vector3(0, 0, face))
			for corner: Vector3 in ([Vector3.ZERO, b, a] if face > 0.0 else [Vector3.ZERO, a, b]):
				tool.add_vertex(corner + lift)
	for i: int in SIDES:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / SIDES)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / SIDES)
		var deep := Vector3(0, 0, thick)
		for pair: Array in [[a, deep], [b, deep], [a, -deep], [b, deep], [b, -deep], [a, -deep]]:
			tool.set_normal(pair[0])
			tool.add_vertex((pair[0] as Vector3) * radius + (pair[1] as Vector3))


func _make_board() -> void:
	_cards = JukeboxCards.new()
	var sheet := QuadMesh.new()
	sheet.size = BOARD
	sheet.material = _cards.on_a_screen(self, Vector2i(1360, 600))
	# The board leans back between these two edges.
	var low := Vector3(0, 0.648, 0.348)
	var high := Vector3(0, 0.893, 0.2045)
	var board := part(sheet, Vector3.ZERO)
	var up := (high - low).normalized()
	board.basis = Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
	board.position = (low + high) / 2.0 + board.basis.z * 0.003
	# Glass over the works, and the maker's name on it.
	var outline := PackedVector2Array([Vector2(-0.365, 0.9)])
	for i: int in 21:
		outline.append(Vector2(-0.365 * cos(PI * i / 20.0), 1.02 + 0.365 * sin(PI * i / 20.0)))
	outline.append(Vector2(0.365, 0.9))
	part(Shapes.prism(outline, 0.004, Blocks.material("glass")), Vector3(0, 0, 0.18))
	_sign = words("Starliner", 0.1, Vector3(0, 1.275, 0.186), Color("ff9a5c"), "script")
	_sign.shaded = false


func _make_speaker() -> void:
	Sounds.set_up()
	# A bus of its own tells the lights how loud the music is.
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, Sounds.ROOM_BUS)
	_speaker = AudioStreamPlayer3D.new()
	_speaker.bus = BUS
	_speaker.position = Vector3(0, 0.45, 0.3)
	_speaker.volume_db = 2.0
	_speaker.unit_size = 6.0
	_speaker.max_distance = 42.0
	_speaker.attenuation_filter_cutoff_hz = 4500.0
	_speaker.attenuation_filter_db = -14.0
	_speaker.finished.connect(_on_song_ended)
	add_child(_speaker)
