class_name LabSignals
extends Prop
## What the machines of the signals room share: where the antenna points, what the
## receiver hears, the tapes, the computer's tape and the answers sent. It must be the
## first prop of the room. The machines ask it and listen to its signals.
##
## data/secret_lab/signals.json has the messages. tools/assets/lab_signals.py writes it.

signal changed(what: StringName)
## A line for the teleprinter.
signal typed(line: String)
## A page for the line printer: its lines and its name.
signal printed(lines: Array, title: String)
## Something in the sky answers: 40 lamps as "0" and "1".
signal answered(id: String, pattern: String)

const GROUP := &"lab_signals"
const BANDS: Array[int] = [1000, 500, 250, 100, 50, 20] # Kilocycles
const LOWEST := 1410.0 # Megacycles
const HIGHEST := 1430.0
const BEAM := 7.0 # Degrees
const PULSES := 24.0 # A second
const TAPING := 7.0 # Seconds
const REPLY_AFTER := 9.0
const LATE := 3.2 # How long after the player their steps come back
const NOISE := "noise"
const COLUMNS := 8
const ROWS := 5
const ROOM := Rect2(-20, 1.3, 10.5, 8)
const PLAN := Vector2i(31, 23) # The picture of this room, in dots
const NEAR := 11.0

var bearing := 180.0
var height := 84.0
var frequency := 1428.6
var band := 0
var speaker_on := true
var volume := 0.7
## By id, or id and "+" for a reply: {"id", "reply", "bits", "clear", "bearing", "height"}.
var tapes: Dictionary = {}
var newest := ""
## The tape on drive 1.
var loaded := ""
var width := 26
## Pictures that have stood up straight.
var seen: Array = []
var pattern := "0".repeat(COLUMNS * ROWS)
var sent := 1914
var replies := 0
var answered_to: Array = []
## The source an answer has gone to and not yet come back from.
var waiting := ""
var last_sent := ""

## What the receiver hears now.
var hearing: Dictionary = {}
var clarity := 0.0 # 0 to 1
var presence := 0.0 # How plainly anything is there, before the bandwidth is right
var taping := 0.0
var transmitting := 0.0
var clock := 0.0
## Set while pictures are taken, when no player is about.
var on_show := false
## A knock in the sound of the player's own steps, which dies away.
var knock := 0.0

var _sources: Array = []
var _player: Player
var _due: Array[float] = []
var _steps: Array[Dictionary] = [] # when, x, z
var _trail: Array[Vector2] = []
var _reply_in := 0.0
var _taped_clear := 0.0
var _taped := {}
var _was_away := false


static func of(node: Node) -> LabSignals:
	return node.get_tree().get_first_node_in_group(GROUP) as LabSignals if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_sources = Building.read_json("res://data/secret_lab/signals.json").sources
	FloorManager.when_complete(_start)


func _start() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null:
		_player.stepped.connect(_on_step)
	var lab := SecretLab.of(self)
	if lab != null:
		lab.news.connect(_on_news)


func sources() -> Array:
	return _sources


func source(id: String) -> Dictionary:
	for one: Dictionary in _sources:
		if one.id == id:
			return one
	return {}


func is_near() -> bool:
	return on_show or _player != null and _player.global_position.distance_to(global_position) < NEAR


# --- Listening


## Steers the antenna by some degrees.
func steer(by: Vector2) -> void:
	bearing = clampf(bearing + by.x, 90.0, 270.0)
	height = clampf(height + by.y, 0.0, 90.0)
	listen()


## Points the antenna at a source and, if asked, tunes the receiver to it. For pictures.
func show_source(id: String, tuned := false) -> void:
	on_show = true
	var one := source(id)
	steer(Vector2(float(one.bearing) - bearing, float(one.height) - height))
	if tuned:
		tune(float(one.frequency) - frequency)
		set_band(4)


func tune(by: float) -> void:
	frequency = clampf(frequency + by, LOWEST, HIGHEST)
	listen()


func set_band(index: int) -> void:
	band = clampi(index, 0, BANDS.size() - 1)
	listen()
	changed.emit(&"band")


## The angle in degrees between the antenna and a place in the sky.
func apart(one: Dictionary) -> float:
	return rad_to_deg(_way(bearing, height).angle_to(_way(one.bearing, one.height)))


## How strongly the antenna picks a source up, from 0 to 1.
func beam(one: Dictionary) -> float:
	return exp(-pow(apart(one) / BEAM, 2.0))


## Works out what is heard with things as they stand.
func listen() -> void:
	hearing = {}
	clarity = 0.0
	presence = 0.0
	var pass_low := frequency - BANDS[band] / 2000.0
	var pass_high := frequency + BANDS[band] / 2000.0
	for one: Dictionary in _sources:
		var half := float(one.wide) / 2000.0
		var through := (minf(pass_high, one.frequency + half) - maxf(pass_low, one.frequency - half)) / (half * 2.0)
		var strong := beam(one) * clampf(through, 0.0, 1.0)
		if strong > presence:
			presence = strong
			hearing = one
	if presence > 0.02:
		var ratio := 1.05 * presence / sqrt(BANDS[band] / 50.0)
		clarity = smoothstep(0.1, 0.85, ratio)
	else:
		hearing = {}


static func _way(at: float, up: float) -> Vector3:
	return Vector3(0, 0, -1).rotated(Vector3.RIGHT, deg_to_rad(up)).rotated(Vector3.UP, -deg_to_rad(at))


## Which source the antenna is on, or "".
func target() -> String:
	for one: Dictionary in _sources:
		if beam(one) > 0.3:
			return one.id
	return ""


## A pulse of what is being heard, 1 or 0, at a moment in seconds.
func pulse(time: float) -> float:
	if hearing.is_empty():
		return 0.0
	if hearing.get("live", false):
		return knock
	if hearing.id == "tick":
		return 1.0 if fposmod(time, 1.3) < 0.06 else 0.0
	var rows: Array = hearing.picture
	var wide := String(rows[0]).length()
	var index := int(time * PULSES) % (wide * rows.size())
	return 1.0 if rows[index / wide][index % wide] == "#" else 0.0


# --- Tape


func start_tape() -> bool:
	if taping > 0.0:
		return false
	taping = TAPING
	_taped_clear = clarity
	_taped = hearing
	changed.emit(&"taping")
	return true


func _finish_tape() -> void:
	# What it was on for the last of it counts, so a late touch of the dial still helps.
	if clarity > _taped_clear:
		_taped_clear = clarity
		_taped = hearing
	if _taped_clear < 0.12 or _taped.is_empty():
		_keep_tape(NOISE, false, _noise(713), 0.0)
		typed.emit("TAPED 7 SECONDS OF SKY. NOTHING IN IT BUT SKY.")
	else:
		_keep_tape(_taped.id, false, _scratch(bits_of(_taped, false), _taped_clear), _taped_clear)
		typed.emit("TAPED %s. %s." % [_taped.letter, "CLEAN" if _taped_clear > 0.8 else "SOME SNOW" if _taped_clear > 0.45 else "MOSTLY SNOW"])


func _keep_tape(id: String, reply: bool, bits: String, clear: float) -> void:
	var key := id + ("+" if reply else "")
	tapes[key] = {"id": id, "reply": reply, "bits": bits, "clear": clear, "bearing": roundi(bearing), "height": roundi(height)}
	newest = key
	if loaded == key: # The old one is wound off.
		loaded = ""
		changed.emit(&"loaded")
	changed.emit(&"tapes")


## The pulses of a message, one letter for each dot.
func bits_of(one: Dictionary, reply: bool) -> String:
	if one.get("live", false):
		return _plan(reply)
	return "".join(PackedStringArray(one.reply if reply else one.picture)).replace("#", "1").replace(".", "0")


func _noise(count: int) -> String:
	var made := ""
	for i: int in count:
		made += "1" if randf() < 0.35 else "0"
	return made


func _scratch(bits: String, clear: float) -> String:
	var odds := 0.3 * pow(1.0 - clear, 1.4)
	var made := bits
	for i: int in made.length():
		if randf() < odds:
			made[i] = "0" if made[i] == "1" else "1"
	return made


## What is written on a reel's box.
func label_of(key: String) -> String:
	if key.begins_with(NOISE):
		return "SKY"
	var tape: Dictionary = tapes.get(key, {})
	var letter := String(source(String(tape.get("id", ""))).get("letter", "?"))
	return "%s ANSWER" % letter if tape.get("reply", false) else "SIGNAL %s" % letter


## This room from above, with where the player walked. In a reply somebody else walks too.
func _plan(reply: bool) -> String:
	var dots := PackedByteArray()
	dots.resize(PLAN.x * PLAN.y)
	for x: int in PLAN.x:
		for y: int in PLAN.y:
			var wall := x == 0 or y == 0 or x == PLAN.x - 1 or y == PLAN.y - 1
			dots[y * PLAN.x + x] = 1 if wall else 0
	for gap: Vector2 in [Vector2(-14.5, 1.3), Vector2(-12.0, 9.3)]: # The doors
		var at := _dot(gap)
		for x: int in [-1, 0, 1]:
			dots[at.y * PLAN.x + at.x + x] = 0
	var trail := _trail
	if trail.is_empty():
		trail = [Vector2(-14.5, 2.6), Vector2(-15.2, 3.4), Vector2(-16.0, 4.1), Vector2(-16.8, 4.7), Vector2(-17.6, 5.0)]
	for i: int in trail.size():
		var at := _dot(trail[i])
		dots[at.y * PLAN.x + at.x] = 1
		if reply:
			var behind := _dot(trail[maxi(i - 2, 0)] + Vector2(0.75, 0.75))
			dots[behind.y * PLAN.x + behind.x] = 1
	var last := _dot(trail[-1]) # A cross where they stand.
	for arm: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var spot := (last + arm).clamp(Vector2i.ONE, PLAN - Vector2i(2, 2))
		dots[spot.y * PLAN.x + spot.x] = 1
	var made := ""
	for dot: int in dots:
		made += "1" if dot == 1 else "0"
	return made


func _dot(at: Vector2) -> Vector2i:
	var part := (at - ROOM.position) / ROOM.size
	return Vector2i((part * Vector2(PLAN - Vector2i.ONE)).round()).clamp(Vector2i.ZERO, PLAN - Vector2i.ONE)


# --- The computer's picture


func load_tape(key: String) -> void:
	loaded = key if tapes.has(key) else ""
	changed.emit(&"loaded")


func pulses() -> String:
	return String((tapes.get(loaded, {}) as Dictionary).get("bits", ""))


func set_width(new_width: int) -> void:
	width = clampi(new_width, 8, 40)
	changed.emit(&"width")


## The width at which the loaded tape makes its picture, or 0 for noise.
func right_width() -> int:
	var tape: Dictionary = tapes.get(loaded, {})
	var about := source(String(tape.get("id", "")))
	if about.is_empty():
		return 0
	if about.get("live", false):
		return PLAN.x
	return String((about.reply if tape.reply else about.picture)[0]).length()


func stands_up() -> bool:
	return not loaded.is_empty() and width == right_width()


## Notes that the picture came out. Called once the player has had a look at it.
func see() -> void:
	if stands_up() and not loaded in seen:
		seen.append(loaded)
		typed.emit("PICTURE HOLDS AT WIDTH %d. TAPE %s." % [width, label_of(loaded)])
		changed.emit(&"seen")


## Puts the picture on paper, a star for each dot.
func print_picture() -> void:
	var bits := pulses()
	if bits.is_empty():
		return
	var tape: Dictionary = tapes[loaded]
	var lines: Array = ["%s   PULSES %d   WIDTH %d   LEFT OVER %d" % [label_of(loaded), bits.length(), width, bits.length() % width], ""]
	for at: int in range(0, bits.length(), width):
		var line := ""
		for i: int in range(at, mini(at + width, bits.length())):
			line += "* " if bits[i] == "1" else "  "
		lines.append(line)
	lines.append("")
	if stands_up() and float(tape.clear) > 0.3:
		var about := source(tape.id)
		lines.append(String(about.replies if tape.reply else about.says))
	else:
		lines.append("NO PICTURE AT THIS WIDTH.")
	printed.emit(lines, "Picture of %s" % label_of(loaded).to_lower())


# --- Answering


func toggle(column: int, row: int) -> bool:
	var at := row * COLUMNS + column
	pattern[at] = "0" if pattern[at] == "1" else "1"
	changed.emit(&"pattern")
	return pattern[at] == "1"


func clear_pattern() -> void:
	pattern = "0".repeat(COLUMNS * ROWS)
	changed.emit(&"pattern")


## Sends the lamps as they stand to wherever the antenna points.
func send() -> bool:
	if transmitting > 0.0 or not waiting.is_empty():
		return false
	transmitting = 3.0
	sent += 1
	last_sent = pattern
	var lab := SecretLab.of(self)
	if lab != null:
		lab.tell(&"signal", {"sent": true})
	var where := target()
	typed.emit("SENT %d. BEARING %03d HEIGHT %02d. %d TONES." % [sent, roundi(bearing), roundi(height), pattern.count("1")])
	if where.is_empty() or source(where).get("silent", false):
		_tell_nobody(not where.is_empty())
	else:
		waiting = where
		_reply_in = REPLY_AFTER
	changed.emit(&"sent")
	return true


func _tell_nobody(at_the_clock: bool) -> void:
	await get_tree().create_timer(6.0, false).timeout
	typed.emit("NO REPLY FROM F. IT TICKS. STARS DO NOT ANSWER." if at_the_clock else "NO REPLY. NOTHING IS KNOWN TO BE THERE. TRY A, B OR C.")


## What comes back: their lamps, each with another beside it, and one more.
func echo_of(lamps: String) -> String:
	var made := lamps
	for row: int in ROWS:
		for column: int in COLUMNS:
			if lamps[row * COLUMNS + column] == "1":
				made[(row - 1 if row > 0 else row + 1) * COLUMNS + column] = "1"
	for column: int in COLUMNS:
		if made[(ROWS - 1) * COLUMNS + column] == "0":
			made[(ROWS - 1) * COLUMNS + column] = "1"
			break
	return made


func _reply() -> void:
	var id := waiting
	waiting = ""
	var about := source(id)
	replies += 1
	if not id in answered_to:
		answered_to.append(id)
	_keep_tape(id, true, bits_of(about, true), 1.0)
	typed.emit("*** SIGNAL IN ***")
	typed.emit("FROM %s, 9 SECONDS AFTER YOURS." % about.letter)
	typed.emit("IT SENT YOURS BACK, WITH ONE MORE.")
	typed.emit("THEN A PICTURE. THE RECORDER HAS IT.")
	if id == "steps":
		typed.emit("IT IS VERY CLOSE.")
	answered.emit(id, echo_of(last_sent))
	changed.emit(&"answered")
	var lab := SecretLab.of(self)
	if lab != null:
		lab.tell(&"signal", {"sent": false})
	SecretLab.stamp(self, "signal")
	fact("lab_signal_" + id)


# --- Time passing


func _process(delta: float) -> void:
	clock += delta
	knock = maxf(knock - delta * 7.0, 0.0)
	if transmitting > 0.0:
		transmitting -= delta
		if transmitting <= 0.0:
			changed.emit(&"sent")
	if taping > 0.0:
		taping -= delta
		if clarity > _taped_clear and not hearing.is_empty():
			_taped_clear = clarity
			_taped = hearing
		if taping <= 0.0:
			taping = 0.0
			_finish_tape()
			changed.emit(&"taping")
	if not waiting.is_empty():
		_reply_in -= delta
		if _reply_in <= 0.0:
			_reply()
	if not hearing.is_empty() and hearing.get("live", false):
		_walk_back()


## Sounds the player's steps again, some seconds late. While they stand still, the last
## few go round.
func _walk_back() -> void:
	while not _due.is_empty() and _due[0] <= clock:
		_due.pop_front()
		knock = 1.0
		changed.emit(&"step")
	if _due.is_empty() and (_steps.is_empty() or clock - float(_steps[-1].when) > LATE + 1.5):
		var last := _steps.slice(-7)
		var start := clock + 1.8
		if last.is_empty():
			for i: int in 5:
				_due.append(start + i * 0.52)
		for step: Dictionary in last:
			_due.append(start + minf(float(step.when) - float(last[0].when), 6.0))


func _on_step(_speed: float) -> void:
	var at := Vector2(_player.global_position.x, _player.global_position.z)
	if not ROOM.has_point(at) or absf(_player.global_position.y - global_position.y) > 1.5:
		return
	if not _steps.is_empty() and clock - float(_steps[-1].when) > LATE + 1.5:
		_due.clear() # Fresh steps cut off the old ones going round.
	_steps.append({"when": clock, "x": at.x, "z": at.y})
	if _steps.size() > 12:
		_steps.pop_front()
	_due.append(clock + LATE)
	_due.sort() # Among the ones still going round.
	if _due.size() > 24:
		_due.pop_front()
	_trail.append(at)
	if _trail.size() > 70:
		_trail.pop_front()


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"flight" and bool(about.get("away", false)) != _was_away:
		_was_away = bool(about.get("away", false))
		typed.emit("ROOF. SOMETHING LEFT THE BUILDING. NOT A PIGEON." if _was_away else "ROOF. IT IS BACK. STILL NOT A PIGEON.")
	elif what == &"field" and bool(about.get("on", false)):
		typed.emit("ROOF. HUM ON ALL BANDS. TELL ROURKE.")


func capture() -> Variant:
	return {"bearing": bearing, "height": height, "frequency": frequency, "band": band, "speaker": speaker_on, "volume": volume,
			"tapes": tapes, "newest": newest, "loaded": loaded, "width": width, "seen": seen, "pattern": pattern,
			"sent": sent, "replies": replies, "answered": answered_to, "waiting": waiting, "last_sent": last_sent}


func restore(state: Variant) -> void:
	bearing = float(state.get("bearing", bearing))
	height = float(state.get("height", height))
	frequency = float(state.get("frequency", frequency))
	band = clampi(int(state.get("band", band)), 0, BANDS.size() - 1)
	speaker_on = bool(state.get("speaker", true))
	volume = float(state.get("volume", volume))
	tapes = (state.get("tapes", {}) as Dictionary).duplicate(true)
	newest = String(state.get("newest", ""))
	loaded = String(state.get("loaded", ""))
	width = int(state.get("width", width))
	seen = (state.get("seen", []) as Array).duplicate()
	pattern = String(state.get("pattern", pattern))
	sent = int(state.get("sent", sent))
	replies = int(state.get("replies", 0))
	answered_to = (state.get("answered", []) as Array).duplicate()
	waiting = String(state.get("waiting", ""))
	last_sent = String(state.get("last_sent", ""))
	if last_sent.length() != pattern.length():
		last_sent = pattern
	_reply_in = REPLY_AFTER
	listen()
	for what: StringName in [&"band", &"tapes", &"loaded", &"width", &"pattern", &"sent", &"speaker"]:
		changed.emit(what)
