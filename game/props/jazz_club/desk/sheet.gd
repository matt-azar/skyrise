class_name LullDeskSheet
extends ScreenStation
## The sheet of manuscript paper on the arranger's desk. Notes are written with the mouse or
## the keys, and heard on the piano beside it. See LullDeskPage for the paper itself.

const TEMPO := 230.0
const HINT := "[Click]  Write or rub out a note   [Wheel]  How long   [Q]  Hear it"
const KEYS_HINT := "[A] [D] [W] [S]  Move the pencil   [Space]  Write   [Q]  Hear it"

var page: LullDeskPage

var _clock := -1.0 # Beats since the riff began to be heard, or -1.
var _ends: Array[Array] = [] # [beat, note]
var _idea := 0
var _sending := false


func _init() -> void:
	screen_size = Vector2(1.16, 0.68)
	pixels = Vector2i(LullDeskPage.PIXELS)
	view_distance = 0.68
	field_of_view = 60.0
	prompt = "Write a riff"
	hint = HINT


func _make_interface() -> Control:
	page = LullDeskPage.new()
	page.asked.connect(_on_asked)
	page.touched.connect(func(place: int) -> void:
		Sounds.play(self, "jazz_desk_pencil", Vector3.ZERO, -14.0, randf_range(0.9, 1.1))
		if _clock < 0.0:
			_tap(LullDeskMusic.note_at(place, page.key), 0.5)
		_keep())
	page.rubbed.connect(func() -> void:
		Sounds.play(self, "jazz_desk_eraser", Vector3.ZERO, -14.0)
		_keep())
	return page


func _ready() -> void:
	super()
	# Paper takes the light of the room, not a glow of its own.
	var glass := get_node(^"Glass") as MeshInstance3D
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = viewport.get_texture()
	paper.roughness = 0.9
	paper.emission_enabled = true # The lamp over it.
	paper.emission_texture = viewport.get_texture()
	paper.emission_energy_multiplier = 0.25
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	(glass.mesh as QuadMesh).material = paper
	glass.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Puts a riff on the paper.
func show_riff(riff: Dictionary) -> void:
	page.notes = (riff.get("notes", []) as Array).duplicate(true)
	page.title = String(riff.get("title", ""))
	page.harmony = bool(riff.get("harmony", true))
	page.copied = bool(riff.get("copied", false))
	page.sent = bool(riff.get("sent", false))
	_redraw()


## What is on the paper now.
func riff() -> Dictionary:
	return {"title": page.title, "notes": page.notes.duplicate(true), "harmony": page.harmony, "copied": page.copied, "sent": page.sent}


func _keep() -> void:
	(owner_table() as LullDeskTable).keep_draft()
	_redraw()


func owner_table() -> Node:
	return get_parent()


func _redraw() -> void:
	page.queue_redraw()
	if not in_use():
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func in_use() -> bool:
	return player != null


func _finish() -> void:
	if page.typing:
		_end_title(false)
	page._hover = Vector2i(-1, -1)
	stop()
	super()


func _on_asked(what: StringName) -> void:
	if what != &"title" and what != &"title_done" and page.typing:
		_end_title(false)
	match what:
		&"length_1", &"length_2", &"length_4":
			page.length = String(what).right(1).to_int()
		&"hear":
			if _clock >= 0.0:
				stop()
			else:
				hear()
		&"unison", &"harmony":
			if page.notes.is_empty():
				Captions.say(self, "There is nothing to copy yet.")
				return
			page.harmony = what == &"harmony"
			page.copied = true
			page.sent = false
			Sounds.play(self, "jazz_desk_pencil", Vector3.ZERO, -8.0, 1.3)
			_keep()
			hear()
		&"idea":
			_take_idea()
		&"clear":
			if not page.notes.is_empty():
				page.notes = []
				page.copied = false
				page.sent = false
				Sounds.play(self, "jazz_desk_crumple", Vector3.ZERO, -8.0)
				_keep()
		&"title":
			page.typing = true
			hint_now("Type its name   [Enter]  Done")
		&"title_done":
			_end_title(false)
		&"send":
			send()
	Sounds.play(self, "click", Vector3.ZERO, -26.0, 1.3)
	_redraw()


## One of Vane's own beginnings, to be changed.
func _take_idea() -> void:
	var ideas: Array = Building.read_json(LullDeskTable.WORDS).ideas
	var idea: Dictionary = ideas[_idea % ideas.size()]
	_idea += 1
	var home := LullDeskMusic.home(page.key)
	page.notes = []
	for note: Array in idea.notes:
		page.notes.append([int(note[0]), clampi(home + int(note[1]), 0, LullDeskMusic.PLACES - 1), int(note[2])])
	page.title = String(idea.title)
	page.copied = false
	page.sent = false
	Captions.say(self, "One of his. Change what you don’t like.")
	_keep()
	hear()


func hint_now(text: String) -> void:
	hint = text
	if player != null:
		player.hint_changed.emit(text)


func send() -> void:
	if page.notes.is_empty():
		Captions.say(self, "The band can’t play an empty page. It has tried.")
		return
	if page.title.strip_edges().is_empty():
		_sending = true
		page.typing = true
		Captions.say(self, "What’s it called?")
		hint_now("Type its name   [Enter]  Send it")
		_redraw()
		return
	stop()
	page.copied = true
	page.sent = true
	Sounds.play(self, "jazz_desk_stamp", Vector3.ZERO, -4.0)
	Sounds.play(self, "jazz_desk_send", Vector3.ZERO, -8.0)
	_keep()
	(owner_table() as LullDeskTable).send(riff())


func _end_title(done: bool) -> void:
	page.typing = false
	page.title = page.title.strip_edges()
	hint_now(HINT)
	_keep()
	if done and _sending:
		_sending = false
		send()
	_sending = false


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		super(event)
		return
	var key := event as InputEventKey
	if page.typing:
		if key == null or not key.pressed:
			return
		get_viewport().set_input_as_handled()
		if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			_end_title(true)
		elif key.keycode == KEY_BACKSPACE:
			page.title = page.title.left(-1)
		elif key.unicode >= 32 and page.title.length() < LullDeskPage.LONGEST_TITLE:
			page.title += char(key.unicode)
		page.sent = false
		_redraw()
		return
	if event.is_action_pressed(&"extra"):
		_on_asked(&"hear")
	elif event.is_action_pressed(&"fire"):
		page.put()
	else:
		var step := Vector2i.ZERO
		for way: Array in [[&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT], [&"forward", Vector2i.DOWN], [&"back", Vector2i.UP]]:
			if event.is_action_pressed(way[0], true):
				step = way[1]
		if step == Vector2i.ZERO:
			return
		page.aim(step)
		if step.y != 0:
			_tap(LullDeskMusic.note_at(page._hover.y, page.key), 0.35)
		hint_now(KEYS_HINT)


# --- Hearing it on the piano

func hear() -> void:
	stop()
	if page.notes.is_empty():
		Captions.say(self, "(Four bars of nothing. Not bad, for nothing.)")
		return
	var piano := Piano.near(self)
	if piano != null:
		piano.stop_roll()
		piano.strings.warm_up()
	_clock = 0.0
	page.playing = true
	set_process(true)
	_redraw()


func stop() -> void:
	_clock = -1.0
	page.playing = false
	page.at = -1.0
	var piano := Piano.near(self)
	if piano != null:
		for end: Array in _ends:
			piano.strings.let_go(int(end[1]))
			piano.keys.release(int(end[1]))
	_ends.clear()
	_redraw()


func _tap(note: int, force: float, beats := 1.2) -> void:
	var piano := Piano.near(self)
	if piano == null:
		return
	piano.keys.press(note, force)
	_ends.append([beats if _clock < 0.0 else _clock + beats, note])
	if _clock < 0.0: # Let go after a moment.
		var end: Array = _ends[-1]
		get_tree().create_timer(beats * 0.4).timeout.connect(func() -> void:
			if _ends.has(end):
				_ends.erase(end)
				piano.keys.release(note))


func _process(delta: float) -> void:
	if _clock < 0.0:
		_follow_band()
		return
	var was := _clock
	_clock += delta * TEMPO / 60.0
	var piano := Piano.near(self)
	for i: int in range(_ends.size() - 1, -1, -1):
		if float(_ends[i][0]) <= _clock:
			if piano != null:
				piano.keys.release(int(_ends[i][1]))
			_ends.remove_at(i)
	for note: Array in page.notes:
		var due := LullDeskMusic.beat_of(float(note[0]))
		if (due > was or (was == 0.0 and due == 0.0)) and due <= _clock:
			var played: Array[int] = []
			if page.copied:
				played.assign(LullDeskRiffs.voices(riff(), note, int(note[0]) / 8).values())
			else:
				played.append(LullDeskMusic.fit(LullDeskMusic.note_at(int(note[1]), page.key), page.key, LullDeskRiffs.BARS[int(note[0]) / 8]))
			for sounds: int in played:
				if not _ends.any(func(end: Array) -> bool: return int(end[1]) == sounds):
					_tap(sounds, 0.62, float(note[2]) * 0.5 * 0.9)
	for beat: int in range(floori(was) + (1 if was > 0.0 else 0), floori(_clock) + 1): # A left hand, so that it swings.
		if beat < 16 and beat % 2 == 0:
			_tap(LullDeskRiffs.BARS[beat / 4] % 12 + 36 + (0 if beat % 4 == 0 else (7 if LullDeskRiffs.BARS[beat / 4] < 9 else -5)), 0.34, 0.9)
	page.at = _clock * 2.0
	page.queue_redraw()
	if _clock >= 16.5:
		stop()


## While the band plays the riff that is on the paper, a line runs along with it.
func _follow_band() -> void:
	var riffs := LullDeskRiffs.of(self)
	var now := riffs.at if riffs != null and page.sent and in_use() else -1.0
	if now != page.at:
		page.at = now
		page.queue_redraw()
