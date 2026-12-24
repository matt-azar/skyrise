class_name LiveLoopDeck
extends Prop
## A tape loop. It keeps what is played on the instruments as notes in time,
## three layers of them, and plays the instruments again by itself.
##
## After a few turns there is one more note on it than anybody played.

signal changed

enum State {EMPTY, ARMED, FIRST, PLAYING, OVER, STOPPED}

const LAYERS := 3
const EXTRA := 3 # The lamp and layer of the note nobody played.
const LONGEST := 60.0
const SHORTEST := 0.8
const MOST_NOTES := 1000
const SLOT := 0.05 # Notes are looked up by the twentieth of a second.
const PATIENCE := 4 # Turns before the extra note.
const NAMES: Array[String] = ["1", "2", "3", ""]

var state := State.EMPTY
var length := 0.0
var clock := 0.0
var turns := 0
## Each layer is a list of [seconds, instrument, note].
var layers: Array[Array] = []
var extra: Array = []

var _slots: Array[Dictionary] = []
var _band: Dictionary[String, LiveInstrument] = {}
var _reels: Array[Node3D] = []
var _lamps: Array[StandardMaterial3D] = []
var _counter: Label3D
var _tag: Label3D
var _hiss: AudioStreamPlayer3D
var _station: PropStation


func _ready() -> void:
	add_to_group(LiveInstrument.DECK)
	remember()
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.155, 1.06, 0.075))
		reel.rotation.x = -0.2
		var spin := pivot(Vector3.ZERO, reel)
		var rim := lathe([Vector2(0.02, 0), Vector2(0.128, 0), Vector2(0.128, 0.004), Vector2(0.02, 0.004)], Vector3(0, 0, 0.012), "#c9b48a r0.3 m0.7", spin)
		rim.rotation.x = PI / 2.0
		var pack := cylinder(0.088 if side < 0 else 0.066, 0.01, Vector3.ZERO, "#3a2216 r0.5", spin)
		pack.rotation.x = PI / 2.0
		for i: int in 3:
			var angle := TAU * i / 3.0
			var hole := cylinder(0.024, 0.0045, Vector3(cos(angle) * 0.075, sin(angle) * 0.075, 0.0145), "#241a14 r0.7", spin)
			hole.rotation.x = PI / 2.0
		var hub := cylinder(0.022, 0.03, Vector3(0, 0, 0.012), "#b8532a r0.4", spin)
		hub.rotation.x = PI / 2.0
		_reels.append(spin)
	for i: int in 4:
		var glow := StandardMaterial3D.new()
		glow.emission_enabled = true
		glow.roughness = 0.3
		_lamps.append(glow)
		var bead := ball(0.0095, Vector3(-0.21 + i * 0.05, 0.845, 0.156), "chrome")
		bead.material_override = glow
		words(NAMES[i], 0.02, Vector3(-0.21 + i * 0.05, 0.818, 0.157), Color("e8dcc0"), "sign")
	_tag = words("IVY", 0.03, Vector3(-0.058, 0.815, 0.158), Color("2a2622"), "hand")
	_tag.rotation.z = 0.08
	var tag_paper := box(Vector3(0.048, 0.022, 0.001), Vector3(0, 0, -0.001), "#ddd2b0 r0.8", _tag)
	tag_paper.name = "Paper"
	_tag.hide()
	_counter = words("000", 0.042, Vector3(0.165, 0.838, 0.157), Color("ffb04a"), "terminal")
	_hiss = loop("loop_radio_reels", Vector3(0, 1.0, 0.1), -26.0, 7.0)
	_station = station("Run the tape loop", "", Vector3(0.62, 0.56, 0.12), Vector3(0, 1.0, 0.14), Vector3(0, 1.3, 0.78), Vector3(0, 0.98, 0.1))
	_station.began.connect(describe)
	_station.pressed.connect(_on_pressed)
	changed.connect(describe)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"layers": layers.duplicate(true), "length": length, "turns": turns, "extra": extra.duplicate(true)}


func restore(saved: Variant) -> void:
	_stop_all()
	length = float(saved.length)
	turns = int(saved.turns)
	layers.clear()
	_slots.clear()
	for layer: Array in saved.layers:
		_add_layer()
		for note: Array in layer:
			_keep(layers.size() - 1, note)
	extra = (saved.extra as Array).duplicate(true)
	state = State.EMPTY if layers.is_empty() else State.STOPPED
	set_process(false)
	_show()


## The pedal: record, close the loop, and record over it.
func tap() -> void:
	sound("radio_tape_clunk", Vector3(0, 0.9, 0.1), -10.0, randf_range(0.97, 1.03))
	match state:
		State.EMPTY:
			state = State.ARMED
		State.ARMED:
			state = State.EMPTY
		State.FIRST:
			_close()
		State.PLAYING:
			if layers.size() < LAYERS:
				_add_layer()
				state = State.OVER
		State.OVER:
			_end_layer()
		State.STOPPED:
			run()
	_show()


## Starts or stops what is on the tape.
func run() -> void:
	if layers.is_empty():
		return
	if state == State.STOPPED:
		clock = -0.001
		state = State.PLAYING
		set_process(true)
	else:
		if state == State.FIRST:
			_close()
		elif state == State.OVER:
			_end_layer()
		state = State.STOPPED
		_stop_all()
		set_process(false)
	_show()


func erase() -> void:
	_stop_all()
	layers.clear()
	_slots.clear()
	extra = []
	length = 0.0
	clock = 0.0
	turns = 0
	state = State.EMPTY
	set_process(false)
	sound("radio_tape_clunk", Vector3(0, 0.9, 0.1), -8.0, 0.8)
	_show()


## An instrument was played by hand. The first note starts the tape.
func hear(who: String, data: Array) -> void:
	if state == State.ARMED:
		_add_layer()
		state = State.FIRST
		clock = 0.0
		set_process(true)
		_show()
	if state in [State.FIRST, State.OVER] and layers.back().size() < MOST_NOTES:
		_keep(layers.size() - 1, [snappedf(maxf(clock, 0.0), 0.001), who, data])


## What the pedal does next, for the hints at each instrument.
func next_step() -> String:
	match state:
		State.EMPTY:
			return "Record a loop"
		State.ARMED:
			return "Tape waits for a note"
		State.FIRST:
			return "Close the loop"
		State.OVER:
			return "End layer %d" % layers.size()
		State.STOPPED:
			return "Run the tape"
	return "Record layer %d" % (layers.size() + 1) if layers.size() < LAYERS else "Tape is full"


func describe() -> void:
	if _station.in_use():
		var hint := "[Space]  " + next_step()
		if not layers.is_empty():
			hint += "   [Q]  %s   [R]  Erase" % ("Run" if state == State.STOPPED else "Stop")
		_station.say_hint(hint)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or LiveInstrument.key(event) == KEY_TAB:
		tap()
	elif event.is_action_pressed(&"extra"):
		run()
	elif LiveInstrument.key(event) == KEY_R and not layers.is_empty():
		erase()


func _process(delta: float) -> void:
	var before := clock
	clock += delta
	for i: int in _reels.size():
		_reels[i].rotation.z -= delta * (2.6 if i == 0 else 3.3)
	if state == State.FIRST:
		if clock > LONGEST:
			_close()
	elif clock < length:
		_sound_between(before, clock)
	else:
		_sound_between(before, length)
		clock = fmod(clock, length)
		turns += 1
		if turns >= PATIENCE and extra.is_empty() and state == State.PLAYING:
			_leave_a_note()
		_sound_between(-0.001, clock)
	_counter.text = "%03d" % (int(maxf(clock, 0.0) * 10.0) % 1000)


## Everything after `from` and up to `to`.
func _sound_between(from: float, to: float) -> void:
	for slot: int in range(maxi(floori(from / SLOT), 0), floori(to / SLOT) + 1):
		for layer: int in _slots.size():
			for note: Array in _slots[layer].get(slot, []):
				if float(note[0]) > from and float(note[0]) <= to:
					_sound(note, layer)
	if not extra.is_empty() and float(extra[0]) > from and float(extra[0]) <= to:
		_sound(extra, EXTRA)
		_lamps[EXTRA].emission_energy_multiplier = 2.6
		create_tween().tween_property(_lamps[EXTRA], "emission_energy_multiplier", 0.5, 1.6)


func _sound(note: Array, layer: int) -> void:
	var player := _instrument(note[1])
	if player != null:
		player.play(note[2], layer)


func _instrument(who: String) -> LiveInstrument:
	if not _band.has(who):
		for node: Node in get_tree().get_nodes_in_group(LiveInstrument.BAND):
			_band[(node as LiveInstrument).part_name] = node as LiveInstrument
	return _band.get(who)


## Ends the first layer. If the drums keep time, the loop fits their bars.
func _close() -> void:
	length = clampf(clock, SHORTEST, LONGEST)
	var drums := _instrument("drums")
	if drums != null and drums.get(&"keeping"):
		var bar: float = drums.get(&"BAR")
		length = clampf(roundf(clock / bar), 1.0, floorf(LONGEST / bar)) * bar
	if clock >= length:
		clock = fmod(clock, length)
		if clock < 0.1:
			_sound_between(-0.001, clock)
	# Notes past the end of a shortened loop come round at its beginning.
	var notes := layers[0].duplicate()
	layers.clear()
	_slots.clear()
	_add_layer()
	for note: Array in notes:
		_keep(0, [snappedf(fmod(float(note[0]), length), 0.001), note[1], note[2]])
	state = State.PLAYING
	_show()


func _end_layer() -> void:
	if layers.back().is_empty():
		layers.pop_back()
		_slots.pop_back()
	state = State.PLAYING
	_show()


func _add_layer() -> void:
	layers.append([])
	_slots.append({})


func _keep(layer: int, note: Array) -> void:
	layers[layer].append(note)
	var slot := floori(float(note[0]) / SLOT)
	if not _slots[layer].has(slot):
		_slots[layer][slot] = []
	_slots[layer][slot].append(note)


## One soft note, in the longest quiet part, that suits the others.
func _leave_a_note() -> void:
	var moments: Array[float] = []
	var pitches: Array[int] = []
	for layer: Array in layers:
		for note: Array in layer:
			moments.append(float(note[0]))
			var player := _instrument(note[1])
			var pitch := player.pitch_of(note[2]) if player != null else -1.0
			if pitch > 0.0:
				pitches.append(roundi(pitch))
	if moments.is_empty():
		return
	moments.sort()
	var at := 0.0
	var widest := -1.0
	for i: int in moments.size():
		var next := moments[i + 1] if i + 1 < moments.size() else moments[0] + length
		if next - moments[i] > widest:
			widest = next - moments[i]
			at = fmod(moments[i] + widest * 0.62, length)
	var pitch := 76
	if not pitches.is_empty():
		pitch = pitches[pitches.size() / 2] + 7
		while pitch < 72:
			pitch += 12
		while pitch > 86:
			pitch -= 12
	extra = [snappedf(at, 0.001), "vibes", [pitch, 0.32]]
	Facts.put("radio.extra_note")
	_show()


func _stop_all() -> void:
	for layer: int in EXTRA + 1:
		for who: String in ["theremin", "vibes", "bass", "drums"]:
			var player := _instrument(who)
			if player != null:
				player.hush(layer)


func _show() -> void:
	var turning := state in [State.FIRST, State.PLAYING, State.OVER]
	for i: int in 4:
		var recording := (i == 0 and state in [State.ARMED, State.FIRST]) or (state == State.OVER and i == layers.size() - 1)
		var kept := i < layers.size() if i < EXTRA else not extra.is_empty()
		var tint := Color("ff3020") if recording else Color("ffb04a")
		_lamps[i].albedo_color = tint.darkened(0.0 if kept or recording else 0.75)
		_lamps[i].emission = tint
		_lamps[i].emission_energy_multiplier = 2.2 if recording else (1.2 if kept and i < EXTRA else (0.5 if kept else 0.0))
	_tag.visible = not extra.is_empty()
	if turning != _hiss.playing:
		if turning:
			_hiss.play()
		else:
			_hiss.stop()
	changed.emit()
