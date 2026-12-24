class_name LullBandMicrophone
extends Prop
## Singing with the band. The words light up in time on the card, and any key held down
## sings them. Tab hums instead, with the keys choosing the notes. The audience is at +Z.

const VOICE := &"voice"
const ENOUGH := 24 # Syllables that make a song.
const SIZE := Vector2(0.56, 0.36)
const FAINT := Color("8b8474")
const INK := Color("20263c")
const HOT := Color("b5452e")

var humming := false
## Syllables sung in this tune, by line and place.
var sung: Dictionary[Vector2i, bool] = {}

var _station: PropStation
var _held: Dictionary[Key, int] = {} # The note a key hums, or -1.
var _note := -1
var _until := 0.0
var _line := -1
var _at := -1
var _verse := 0 # Syllables since the last applause.
var _title: Label3D
var _before: Label3D
var _now: Label3D
var _lit: Label3D
var _after: Label3D
var _foot: Label3D


func _ready() -> void:
	_station = station("Sing one", "", Vector3(0.36, 0.7, 0.36), Vector3(0, 1.2, 0), Vector3(-0.02, 1.56, -0.5), Vector3(0.06, 1.34, 0.4))
	_station.event_name = &"item_used"
	_station.pressed.connect(_on_input)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	var card := pivot(Vector3(0.36, 1.26, 0.17))
	card.rotation_degrees = Vector3(-14, 212, 0)
	rounded(Vector3(SIZE.x, SIZE.y, 0.004), 0.0015, Vector3(0, 0, -0.0025), "#e9e0c8 r0.85 g0.2", card)
	_title = _line_of(0.02, 0.145, "serif_italic", FAINT, card)
	_before = _line_of(0.022, 0.09, "serif", FAINT, card)
	_now = _line_of(0.027, 0.03, "serif_bold", INK, card)
	_lit = _line_of(0.027, 0.03, "serif_bold", HOT, card)
	_lit.position.z += 0.0012
	_lit.render_priority = 1
	_after = _line_of(0.022, -0.035, "serif", FAINT, card)
	_foot = _line_of(0.017, -0.135, "serif", FAINT, card)
	_rest()


func _line_of(height: float, y: float, font: String, color: Color, card: Node3D) -> Label3D:
	var label := words("", height, Vector3(-SIZE.x / 2.0 + 0.022, y, 0.001), color, font, card)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.visibility_range_end = 6.0
	return label


func _begin() -> void:
	sung.clear()
	_line = -1
	_verse = 0
	var band := LullBand.of(self)
	if band != null:
		band.sit_in(VOICE)
	_say_keys()


func _say_keys() -> void:
	_station.say_hint("Letters and numbers hum notes that fit      [Tab] Sing the words" if humming
			else "Hold any letter to sing the words      [1] to [6] Call a tune      [Enter] Count the band in      [Tab] Hum instead")


func _finish() -> void:
	_held.clear()
	_quiet()
	var band := LullBand.of(self)
	if band != null and band.sitting == VOICE:
		band.get_up()
	_rest()


func _rest() -> void:
	_title.text = "For the singer"
	_before.text = ""
	_now.text = "Step up. Nobody's listening."
	_lit.text = ""
	_after.text = ""
	_foot.text = "Low lights, please.  I."


func _on_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var code := key.physical_keycode
	var band := LullBand.of(self)
	if not key.pressed:
		if _held.has(code):
			var note := _held[code]
			_held.erase(code)
			if humming and note >= 0 and band != null:
				band.let_go(VOICE, note)
			elif _held.is_empty():
				_quiet()
		return
	if code == KEY_TAB:
		humming = not humming
		_held.clear()
		_quiet()
		_say_keys()
	elif code in [KEY_ENTER, KEY_KP_ENTER]:
		if band != null and not band.playing and not band.counting:
			_call(band, band.up_next())
	elif not humming and code >= KEY_1 and code <= KEY_6:
		if band != null:
			_call(band, LullTunes.ORDER[code - KEY_1])
	elif humming:
		var step := -1
		for row: int in LullBandPlaying.ROWS.size():
			if code in LullBandPlaying.ROWS[row]:
				step = row * LullBandPlaying.UP + LullBandPlaying.ROWS[row].find(code)
		if step >= 0 and band != null and not _held.has(code):
			var note := band.scale_note(VOICE, step)
			_held[code] = note
			band.sound_note(VOICE, note, 0.75 if not key.shift_pressed else 0.95, 1.5 if key.shift_pressed else 0.3)
			_count(1)
	elif code == KEY_SPACE or code >= KEY_A and code <= KEY_Z:
		_held[code] = -1
		if band != null and band.playing:
			_sing(band, true)


func _call(band: LullBand, tune: String) -> void:
	sung.clear()
	_line = -1
	band.count_in(tune)


func _process(_delta: float) -> void:
	if not _station.in_use():
		return
	var band := LullBand.of(self)
	if band == null or not band.playing:
		_title.text = "What'll it be?"
		_before.text = ""
		_now.text = "Counting in..." if band != null and band.counting else ""
		_lit.text = ""
		_after.text = ""
		_foot.text = "1 St. Louis Blues   2 After You've Gone   3 Royal Garden\n4 The Saints   5 The Lull   6 Nobody in Particular"
		return
	var beat := band.beat_now()
	if _note >= 0 and beat >= _until:
		_quiet()
	if not _held.is_empty() and not humming:
		_sing(band, false)
	_show(band, beat)


func _lines(band: LullBand) -> Array:
	return band.about(band.tune).words as Array


## The line being sung or coming next, or -1 after the last.
func _line_at(lines: Array, beat: float) -> int:
	for i: int in lines.size():
		var last: Array = lines[i][-1]
		if beat < float(last[0]) + float(last[1]):
			return i
	return -1


## Sings the syllable whose time it is. A key pressed a little early or late still gets it.
func _sing(band: LullBand, pressed: bool) -> void:
	var lines := _lines(band)
	var beat := band.beat_now()
	var line := _line_at(lines, beat - 0.01)
	if line < 0:
		return
	var early := 0.55 if pressed else 0.02
	for i: int in range((lines[line] as Array).size() - 1, -1, -1):
		var word: Array = lines[line][i]
		if beat < float(word[0]) - early:
			continue
		if beat > float(word[0]) + float(word[1]) or sung.has(Vector2i(line, i)) and not pressed:
			return
		var is_new := not sung.has(Vector2i(line, i))
		_quiet()
		sung[Vector2i(line, i)] = true
		_line = line
		_at = i
		_note = LullTunes.sung(int(word[2]))
		_until = float(word[0]) + float(word[1]) * 0.94
		band.sound_note(VOICE, _note, 0.85, 1.0 if i == 0 or float(word[1]) >= 2.0 else 0.0)
		if is_new:
			_count(1)
		return


func _count(more: int) -> void:
	_verse += more
	var band := LullBand.of(self)
	if band == null or not band.playing:
		return
	if sung.size() >= ENOUGH:
		Lull.mark(self, "song")


func _quiet() -> void:
	var band := LullBand.of(self)
	if _note >= 0 and band != null:
		band.let_go(VOICE, _note)
	_note = -1


func _show(band: LullBand, beat: float) -> void:
	var lines := _lines(band)
	var line := _line_at(lines, beat)
	_put(_title, band.about(band.tune).title)
	if line < 0:
		for label: Label3D in [_before, _now, _lit, _after]:
			_put(label, "")
		_put(_foot, "That's all the words there are. The band has it.")
		if _verse >= 12:
			band.applaud()
		_verse = 0
		return
	var starts := float(lines[line][0][0])
	if _verse >= 12 and starts - beat > 6.0: # The horns have it now.
		_verse = 0
		band.applaud()
	_put(_before, LullTunes.text_of(lines[line - 1]) if line > 0 else "")
	_put(_now, LullTunes.text_of(lines[line]))
	_put(_after, LullTunes.text_of(lines[line + 1]) if line + 1 < lines.size() else "")
	var reached := 0
	for word: Array in lines[line]:
		if beat >= float(word[0]) - 0.05:
			reached += 1
	_put(_lit, LullTunes.text_of((lines[line] as Array).slice(0, reached)).trim_suffix(" "))
	var wait := starts - beat
	_put(_foot, "You're in in %d bars" % ceili(wait / 4.0) if wait > 8.0 else "Ready... %d" % ceili(wait) if wait > 0.0 else "Hum anything" if humming else "Hold a key and sing")


func _put(label: Label3D, text: String) -> void:
	if label.text != text:
		label.text = text
