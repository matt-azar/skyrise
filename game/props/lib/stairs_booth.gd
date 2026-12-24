class_name LibStairsBooth
extends Prop
## A listening booth: a dial of six recordings, a horn, a card with the words, a
## curtain. Real voices, from data/grand_library/stairs_recordings.json, which
## also holds the time of every line. Leaving the booth stops them.
##
## Past 6 on the first booth's dial is a place with no number. It plays something
## that isn't in the list, once.

const LIST := "res://data/grand_library/stairs_recordings.json"
const FOLDER := "res://art/grand_library/stairs/voices/"
const BACK := -0.62
const DIAL := Vector3(-0.32, 0.9, BACK + 0.1)
const HORN := Vector3(-0.32, 1.4, BACK + 0.3)
const CARD := Vector3(0.13, 1.3, BACK + 0.102)
const ROOM := 0.48 ## The width of a line on the card.
const SHOWN := 11 ## Lines on the card at once.
const LINE := 0.034
const INK := Color("2a2018")
const FADED := Color("8d7f64")
const UNLISTED := "unlisted"
const ENOUGH := 20.0 ## Seconds that count as having listened.

@export var booth := "old"
@export var number := 1

var chosen := 0
var is_playing := false
var is_drawn := false
var time := 0.0
var station_here: PropStation

static var _list: Dictionary = {}

var _speaker: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _dial: Node3D
var _title: Label3D
var _by: Label3D
var _lines: Array[Label3D] = []
var _foot: Label3D
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _curtain: Node3D
var _aside: Interactable
var _across: Interactable
var _line := -2
var _tween: Tween


func _ready() -> void:
	words(["I", "II", "III"][number - 1], 0.075, Vector3(0, 1.9, 0.632), INK, "serif_bold")
	_dial = pivot(DIAL)
	_dial.rotation.x = PI / 2.0
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.016, 0.02, 0.1), 0.004, "#4a3220 r0.5"), Vector3(0, 0.04, -0.012)],
		[Ironwork.box(Vector3(0.004, 0.004, 0.03), 0.0, "#e8dcc0 r0.6"), Vector3(0, 0.051, -0.044)]]), Vector3.ZERO, _dial)
	cylinder(0.022, 0.03, Vector3(0, 0.03, 0), "#c39a4a r0.35 m0.85", _dial)
	for i: int in 6:
		var way := _angle(i)
		words(str(i + 1), 0.022, DIAL + Vector3(sin(way) * 0.069, cos(way) * 0.069, 0.036), INK, "serif_bold").visibility_range_end = 4.0
	_title = _label(CARD + Vector3(0, 0.3, 0), 0.03, "serif_bold", INK)
	_by = _label(CARD + Vector3(0, 0.267, 0), 0.0165, "serif_italic", Color("5a4c34"))
	for i: int in SHOWN:
		var label := _label(CARD + Vector3(-ROOM / 2.0, 0.215 - i * LINE, 0), 0.021, "serif", FADED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines.append(label)
	_foot = _label(CARD + Vector3(0, -0.31, 0), 0.0135, "serif", Color("6b5d44"))
	# A small lamp with a lapis shade, over the card
	tube([Vector3(0.13, 1.67, BACK + 0.08), Vector3(0.13, 1.72, BACK + 0.12), Vector3(0.13, 1.72, BACK + 0.2)], 0.008, "#c39a4a r0.35 m0.85")
	lathe([Vector2(0.07, 0), Vector2(0.066, 0.02), Vector2(0.045, 0.045), Vector2(0.014, 0.055)] as Array[Vector2], Vector3(0.13, 1.67, BACK + 0.2), "#3f66c4 r0.2 g0.5")
	_bulb = ball(0.022, Vector3(0.13, 1.68, BACK + 0.2), "#ffd9a0 g2.6")
	_light = lamp(Vector3(0.1, 1.58, BACK + 0.36), Color("ffcf94"), 0.55, 2.0)
	_light.hide()
	_speaker = AudioStreamPlayer3D.new()
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.position = HORN
	_speaker.unit_size = 1.6
	_speaker.max_distance = 7.0
	add_child(_speaker)
	_hiss = loop("loop_lib_stairs_horn", HORN, -26.0, 4.0)
	_curtain = pivot(Vector3(-0.47, 0.0, 0.52))
	part(_cloth(), Vector3.ZERO, _curtain)
	_curtain.scale.x = 0.17
	_aside = handle("Draw the curtain", Vector3(0.2, 1.6, 0.14), Vector3(-0.4, 0.95, 0.54), _draw)
	_across = handle("Open the curtain", Vector3(0.98, 1.6, 0.1), Vector3(0, 0.95, 0.54), _draw)
	_across.collision_layer = 0
	station_here = station("Sit and listen", "A and D: turn the dial     E: play or stop", Vector3(0.9, 1.1, 0.3), Vector3(0, 1.15, BACK + 0.16), Vector3(0.05, 1.3, 0.16), Vector3(0.05, 1.27, BACK))
	station_here.began.connect(_sit)
	station_here.finished.connect(_rise)
	station_here.pressed.connect(_pressed)
	_show()
	set_process(false)
	remember()


## The recordings of this booth, in the order of the dial.
func recordings() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	return _list[booth]


func places() -> int:
	return 7 if booth == "old" else 6


## What the dial points at. Past the last number there may be something else.
func current() -> Dictionary:
	if chosen < 6:
		return recordings()[chosen]
	return _list[UNLISTED] if not _was_heard() else {}


func _was_heard() -> bool:
	var library := Lanthorn.of(self)
	return library != null and library.memory.get("stairs_unlisted", false)


func _sit() -> void:
	_light.show()
	sound("lib_stairs_stool", Vector3(0, 0.5, 0.2), -16.0)
	_show()


func _rise() -> void:
	stop()
	_light.hide()


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		dial(1)
	elif event.is_action_pressed(&"left"):
		dial(-1)
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		if is_playing:
			stop()
		else:
			play()


func dial(by: int) -> void:
	stop()
	chosen = posmod(chosen + by, places())
	sound("lib_stairs_dial", DIAL, -8.0, randf_range(0.95, 1.05))
	_show()


func play() -> void:
	sound("lib_stairs_needle", HORN, -10.0)
	_hiss.play()
	is_playing = true
	time = 0.0
	_line = -2
	set_process(true)
	var about := current()
	if about.is_empty():
		return
	_speaker.stream = load(FOLDER + String(about.id) + ".ogg") as AudioStream
	_speaker.play()
	Lanthorn.of(self).tell(&"listening", {"id": about.id}) if Lanthorn.of(self) != null else null


func stop() -> void:
	if not is_playing:
		return
	is_playing = false
	set_process(false)
	_speaker.stop()
	_hiss.stop()
	if chosen == 6 and time > 4.0 and not _was_heard() and Lanthorn.of(self) != null: # Once.
		Lanthorn.of(self).memory["stairs_unlisted"] = true
	_line = -2
	_show()


func speaker() -> AudioStreamPlayer3D:
	return _speaker


func _process(delta: float) -> void:
	time += delta
	if _speaker.playing and Engine.time_scale == 1.0:
		var heard := _speaker.get_playback_position()
		if absf(heard - time) > 0.25:
			time = heard
	var about := current()
	if about.is_empty():
		if time > 5.0:
			stop()
		return
	if time > minf(ENOUGH, float(about.seconds) * 0.8):
		Lanthorn.stamp(self, "listened")
	var now := line_at(about, time)
	if now != _line:
		_line = now
		_show()
	if time > float(about.seconds) + 0.4:
		stop()


## The number of the line being read at a time, or -1 before the first.
static func line_at(about: Dictionary, at: float) -> int:
	var found := -1
	for i: int in (about.lines as Array).size():
		var line: Array = about.lines[i]
		if not String(line[1]).is_empty() and float(line[0]) <= at + 0.15:
			found = i
	return found


func _show() -> void:
	_dial.rotation.z = -_angle(chosen)
	var about := current()
	var hidden := chosen == 6
	_title.text = "" if hidden else String(about.title)
	_by.text = "" if hidden else String(about.by)
	_foot.text = "" if hidden else "%d    Read by %s\n%s" % [chosen + 1, about.reader, about.date]
	for label: Label3D in [_title, _by, _foot]:
		_fit(label, ROOM)
	for label: Label3D in _lines:
		label.text = ""
	if hidden:
		if about.is_empty():
			if is_playing:
				_lines[4].text = "Nothing is recorded here."
		elif is_playing: # No card: the words come up as they are spoken.
			for i: int in range(maxi(0, _line - 7), _line + 1):
				_put(_lines[i - maxi(0, _line - 7) + 1], about.lines[i][1], i == _line)
		return
	var all: Array = about.lines
	var first := clampi(_line - 4, 0, maxi(0, all.size() - SHOWN)) if is_playing else 0
	for i: int in mini(SHOWN, all.size() - first):
		_put(_lines[i], all[first + i][1], first + i == _line and is_playing)


func _put(label: Label3D, text: String, now: bool) -> void:
	label.text = text
	label.modulate = Color("7a2a22") if now else INK if not is_playing else FADED
	_fit(label, ROOM)


func _label(at: Vector3, height: float, font: String, color: Color) -> Label3D:
	var label := words("", height, at, color, font)
	label.set_meta(&"size", label.pixel_size)
	label.visibility_range_end = 5.0
	return label


func _fit(label: Label3D, room: float) -> void:
	label.pixel_size = label.get_meta(&"size")
	var wide := label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
	if wide > room:
		label.pixel_size *= room / wide


## Where a number is on the dial, clockwise from the top.
func _angle(place: int) -> float:
	return deg_to_rad(-135.0 + 45.0 * place) if place < 6 else deg_to_rad(180.0 - 45.0)


func _draw(_player: Player) -> void:
	is_drawn = not is_drawn
	sound("lib_stairs_curtain", Vector3(0, 1.6, 0.5), -10.0)
	_hang(0.55)


func _hang(seconds: float) -> void:
	_aside.collision_layer = 0 if is_drawn else _layer()
	_across.collision_layer = _layer() if is_drawn else 0
	if _tween != null:
		_tween.kill()
	var wide := 1.0 if is_drawn else 0.17
	if seconds == 0.0:
		_curtain.scale.x = wide
		return
	_tween = create_tween()
	_tween.tween_property(_curtain, "scale:x", wide, seconds).set_trans(Tween.TRANS_SINE)


func _layer() -> int:
	return station_here.collision_layer


## A pleated curtain, 0.94 wide and 1.62 tall, with a brass ring at each fold.
static func _cloth() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := (Blocks.material("#22355c r0.95") as StandardMaterial3D).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	const FOLDS := 9
	const PARTS := 72
	var at := func(i: int, y: float) -> Vector3:
		var along := float(i) / PARTS
		var deep := lerpf(0.02, 0.034, 1.0 - y / 1.75)
		return Vector3(along * 0.94 + sin(along * TAU * FOLDS * 2.0) * 0.008, y, sin(along * TAU * FOLDS) * deep)
	for i: int in PARTS:
		for step: int in 3:
			var low: float = [0.12, 0.6, 1.2][step]
			var high: float = [0.6, 1.2, 1.745][step]
			var corners: Array[Vector3] = [at.call(i, low), at.call(i, high), at.call(i + 1, high), at.call(i + 1, low)]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.set_smooth_group(0)
				tool.add_vertex(corners[corner])
	tool.index()
	tool.generate_normals()
	return tool.commit()


func capture() -> Dictionary:
	return {"chosen": chosen, "drawn": is_drawn}


func restore(state: Variant) -> void:
	chosen = clampi(int((state as Dictionary).get("chosen", 0)), 0, places() - 1)
	is_drawn = bool((state as Dictionary).get("drawn", false))
	_hang(0.0)
	_show()
