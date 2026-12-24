extends Prop
## An answering machine with eight messages, all for the same office. The first
## is from the evening everybody left. The last one is new.

const MESSAGES := 8
const FACE := Vector3(0, 0.0532, 0.0)
const TILT := -1.4626 # 83.8 degrees back from upright.
const KEYS: Array[String] = ["Play", "Skip", "Rewind", "Erase"]

## Erased messages by number. The last one never goes.
var erased: Array[int] = []
var heard := 0 # How many have played to the end.
var at := 0 # The message playing or next.
var is_playing := false

var _face: Node3D
var _count: Label3D
var _lamp: MeshInstance3D
var _keys: Array[MeshInstance3D] = []
var _reels: Array[Node3D] = []
var _cue: Office80Cue
var _hiss: AudioStreamPlayer3D
var _winding: AudioStreamPlayer3D
var _said_none := false


func _ready() -> void:
	remember()
	_face = pivot(FACE)
	_face.rotation.x = TILT
	_cue = Office80Cue.add_to(self, Voice.add_to(self, Vector3(0, 0.06, 0), -2.0))
	_cue.voice.earshot = 5.0
	_hiss = loop("loop_office80_cassette_run", Vector3(0, 0.05, 0), -24.0, 5.0)
	_winding = loop("loop_office80_rewind", Vector3(0, 0.05, 0), -14.0, 9.0)
	for i: int in 4:
		var spot := Vector3(-0.0615 + i * 0.041, -0.082, 0.0085)
		_keys.append(rounded(Vector3(0.036, 0.022, 0.010), 0.002, spot, ["#c79a34 r0.5", "#ece6d4 r0.5", "#ece6d4 r0.5", "#b5562a r0.5"][i], _face))
		var key := handle(KEYS[i], Vector3(0.04, 0.032, 0.03), spot + Vector3(0, 0, 0.004), Callable(self, &"_on_" + KEYS[i].to_lower()), _face)
		key.used.connect(func(_player: Player) -> void: _push(i))
	Office80Print.add(_face, Vector3(0, 0, 0.0142), [["PLAY", 0.0075, -0.0615, -0.0845], ["SKIP", 0.0075, -0.0205, -0.0845],
			["REWIND", 0.0075, 0.0205, -0.0845], ["ERASE", 0.0075, 0.0615, -0.0845]], "#2a2522 r0.8", "bold", 4.0)
	Office80Print.add(_face, Vector3(0, 0, 0.0042), [["MESSAGES", 0.0055, 0.0445, 0.0375], ["CORVANE  RECALL", 0.0065, -0.08, -0.0565, "left"]], "#d8ccb0 r0.8", "bold", 4.0)
	_count = words("8", 0.026, Vector3(0.0545, 0.0625, 0.0062), Color("ff3a20"), "terminal", _face)
	_count.shaded = false
	_count.visibility_range_end = 12.0
	_lamp = box(Vector3(0.006, 0.006, 0.002), Vector3(0.076, 0.0375, 0.0042), "#ff3a20 g2", _face)
	for x: float in [-0.055, -0.013]:
		var reel := pivot(Vector3(x, 0.040, 0.0074), _face)
		for i: int in 3:
			box(Vector3(0.0105, 0.0018, 0.0008), Vector3.ZERO, "#ece6d4 r0.6", reel).rotation.z = i * PI / 3.0
		_reels.append(reel)
	var clock := Timer.new()
	clock.wait_time = 0.7
	clock.autostart = true
	clock.timeout.connect(_blink)
	add_child(clock)
	set_process(false)
	_show()


func capture() -> Variant:
	return {"erased": erased.duplicate(), "heard": heard}


func restore(state: Variant) -> void:
	erased.assign(state.erased)
	heard = int(state.heard)
	_show()


## The messages still on the tape.
func kept() -> Array[int]:
	var left: Array[int] = []
	for i: int in MESSAGES:
		if not i in erased:
			left.append(i)
	return left


func _on_play(_player: Player) -> void:
	fact("office80_answering_machine")
	if is_playing:
		_stop()
		return
	if at >= MESSAGES:
		at = 0
	_run(true)
	var steps: Array = [0.5]
	if kept().size() == 1 and not _said_none:
		_said_none = true
		steps += ["stamp_none", 0.8]
	_cue.add(steps)
	_queue()


## Lines up everything from the current message to the end.
func _queue() -> void:
	var steps: Array = []
	for i: int in kept():
		if i >= at:
			steps += [_reach.bind(i), "stamp_%d" % i, _beep, 0.9, "msg_%d" % i, _beep, 0.9]
	_cue.add(steps + ["stamp_end", _end])


func _reach(message: int) -> void:
	heard = maxi(heard, message)
	at = message
	_show()


func _end() -> void:
	heard = MESSAGES
	at = MESSAGES
	_run(false)
	sound("office80_tape_stop", Vector3(0, 0.05, 0), -10.0)
	_show()


func _on_skip(_player: Player) -> void:
	_cue.stop()
	var next := kept().filter(func(i: int) -> bool: return i > at)
	at = next[0] if not next.is_empty() else 0
	if is_playing:
		_beep()
		_cue.add([0.8])
		_queue()
	_show()


func _on_rewind(_player: Player) -> void:
	_stop()
	at = 0
	_winding.play()
	set_process(true)
	_cue.add([1.6, _winding.stop, set_process.bind(false), _tape_stop])
	if not erased.is_empty():
		# It keeps everything.
		erased.clear()
		_said_none = false
		_cue.add([0.5, "stamp_back"])
	_show()


func _on_erase(_player: Player) -> void:
	var now := at if at < MESSAGES else MESSAGES - 1
	if now in erased:
		now = kept()[0]
	_stop()
	_beep()
	if now == MESSAGES - 1:
		at = kept()[0]
		_cue.add([0.9, "stamp_kept"])
		return
	erased.append(now)
	at = kept().filter(func(i: int) -> bool: return i > now)[0]
	_cue.add([0.9, "stamp_erased"])
	_show()


func _stop() -> void:
	_cue.stop()
	_winding.stop()
	if is_playing:
		_tape_stop()
	_run(false)
	_show()


func _run(on: bool) -> void:
	is_playing = on
	set_process(on)
	if on:
		Sounds.set_up()
		_hiss.play()
	else:
		_hiss.stop()


func _tape_stop() -> void:
	sound("office80_tape_stop", Vector3(0, 0.05, 0), -10.0)


func _beep() -> void:
	sound("office80_beep", Vector3(0, 0.05, 0), -14.0)


func _push(i: int) -> void:
	sound("office80_tape_key", _face.position, -6.0)
	var rest := 0.0085
	_keys[i].position.z = rest - 0.004
	create_tween().tween_property(_keys[i], "position:z", rest, 0.12).set_delay(0.1)


func _blink() -> void:
	if heard < MESSAGES and not is_playing:
		_count.visible = not _count.visible
		_lamp.visible = _count.visible
	elif not _count.visible:
		_show()


func _show() -> void:
	_count.text = str(at + 1) if is_playing and at < MESSAGES else str(kept().size())
	_count.visible = true
	_lamp.visible = heard < MESSAGES or is_playing


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotate_z((14.0 if _winding.playing else -2.4) * delta)
