class_name LabTalksRecorder
extends Prop
## The observers' playback machine. It plays the visitor's own interview, with what they
## answered, or a practice tape. The typist beside it writes down what it hears.
## What the visitor sounds like on tape is not a voice.

const GROUP := &"lab_talks_recorder"
const VISITOR := "visitor"
const MIDDLE := 0.21
const NAMES: Dictionary[String, String] = {"visitor": "Interview 1", "dell": "Practice 3", "crane": "Practice 7", "tull": "Practice 11", "nobody": "Practice 12"}
const WHO: Dictionary[String, String] = {"t": "TULL", "o": "OKAFOR", "d": "DELL", "c": "CRANE"}

var tape := VISITOR
var place := 0
var playing := false
var close := false
## Times a tape has been heard to its end.
var heard: Dictionary = {}

var _voice: Voice
var _reels: Array[Node3D] = []
var _needle: Node3D
var _hiss: AudioStreamPlayer3D
var _light: MeshInstance3D
var _play: Interactable
var _spool: Interactable
var _gap := 0.0
var _winding := 0.0
var _label: MeshInstance3D
var _keys: Array[Node3D] = []
var _whispered := false


## A tape in the hands, to thread here or put back in the rack.
static func hold(id: String) -> Held:
	var held := Held.new(StringName("lab_talks_tape:" + id), NAMES[id], Vector3(0.18, 0.02, 0.18))
	var node := MeshInstance3D.new()
	node.mesh = _box_of(id)
	held.add_child(node)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.18, -0.2, -0.46))
	return held


static func _box_of(id: String) -> ArrayMesh:
	return LabTalksKit.join([[LabTalksKit.box(Vector3(0.18, 0.016, 0.18), "#c9bf9f r0.8"), Vector3(0, 0.008, 0)], [LabTalksKit.printed("t_" + id, 0.178), LabTalksKit.at(0, 0.0165, 0, Vector3(-PI / 2.0, 0, 0))]])


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for side: float in [-1.0, 1.0]:
		var spindle := pivot(Vector3(side * 0.13, MIDDLE + 0.02, 0.118))
		var turning := pivot(Vector3.ZERO, spindle)
		spindle.rotation.x = PI / 2.0
		part(LabTalksKit.reel(0.85 if side < 0 else 0.4, 0.1), Vector3.ZERO, turning)
		_reels.append(turning)
	part(LabTalksKit.join([[LabTalksKit.printed("deck_two", 0.024), Vector3(-0.05, 0.035, 0.1215)], [LabTalksKit.printed("vu", 0.05), Vector3(0.222, 0.055, 0.1215)],
		[LabTalksKit.tube([Vector3(-0.21, MIDDLE - 0.04, 0.13), Vector3(-0.1, 0.092, 0.13), Vector3(0.1, 0.092, 0.13), Vector3(0.21, MIDDLE - 0.04, 0.13)], 0.0016, "#4a2c1c r0.35", 5), Transform3D.IDENTITY],
		[LabTalksKit.soft(Vector3(0.12, 0.04, 0.03), 0.006, "#c9cbc8 r0.3 m0.8"), Vector3(0, 0.098, 0.13)]]), Vector3.ZERO)
	_needle = pivot(Vector3(0.222, 0.033, 0.1225))
	part(LabTalksKit.box(Vector3(0.0012, 0.034, 0.0008), "#a03028 r0.5"), Vector3(0, 0.017, 0), _needle)
	_light = part(LabTalksKit.ball(Vector3.ONE * 0.012, "#7dffa0 g2", 8), Vector3(0.27, 0.1, 0.122))
	for i: int in 2:
		var key := pivot(Vector3(-0.24 + i * 0.42, 0.075, 0.122))
		part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.075, 0.032, 0.018), 0.005, LabTalksKit.IVORY), Vector3(0, 0, 0.006)], [LabTalksKit.printed(["play", "rewind"][i], 0.014), Vector3(0, 0, 0.0155)]]), Vector3.ZERO, key)
		_keys.append(key)
	_play = handle("", Vector3(0.16, 0.12, 0.09), Vector3(-0.23, 0.07, 0.14), func(_player: Player) -> void:
		_press(0)
		run(not playing))
	handle("Rewind", Vector3(0.13, 0.12, 0.09), Vector3(0.17, 0.07, 0.14), func(_player: Player) -> void:
		_press(1)
		rewind())
	_spool = handle("", Vector3(0.5, 0.2, 0.09), Vector3(0, MIDDLE + 0.03, 0.14), _swap)
	_label = part(null, Vector3(0, MIDDLE + 0.02, 0.131))
	_label.visibility_range_end = 0.0
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.1), -2.0)
	_voice.earshot = 7.0
	_voice.said.connect(func(_id: String) -> void: _gap = 0.4)
	_hiss = loop("loop_lab_talks_hiss", Vector3(0, 0.2, 0), -18.0, 6.0)
	_show()


func capture() -> Variant:
	return {"tape": tape, "place": place, "heard": heard}


func restore(state: Variant) -> void:
	tape = String(state.get("tape", VISITOR))
	place = int(state.get("place", 0))
	heard = (state.get("heard", {}) as Dictionary).duplicate()
	_show()


## What is on the tape now: ["t_open"] for a line, or ["", "By elevator"] for the visitor.
func contents() -> Array:
	if tape == VISITOR:
		var interview := LabTalksInterview.of(self)
		return interview.record if interview != null else []
	return (LabTalksKit.words().tapes[tape].lines as Array).map(func(line: String) -> Array: return ["", "(Something answers.)"] if line == "visitor" else [line])


func set_close(now: bool) -> void:
	close = now
	_voice.volume_db = 5.0 if now else -2.0


func rewind() -> void:
	if playing:
		run(false)
	place = 0
	_winding = 1.5
	set_process(true)
	sound("lab_talks_rewind", Vector3(0, 0.2, 0.1), -8.0)


func run(now: bool) -> void:
	playing = now
	_gap = 0.9
	if now:
		if place >= contents().size():
			place = 0
		if place == 0 and _typist() != null:
			_typist().head(NAMES[tape])
		_hiss.play()
		set_process(true)
	else:
		_hiss.stop()
		if _voice.is_speaking():
			_voice.quiet()
			place = maxi(place - 1, 0)
	_show()


func _process(delta: float) -> void:
	if _winding > 0.0:
		_winding -= delta
		for reel: Node3D in _reels:
			reel.rotation.y += delta * 16.0
		return
	if not playing:
		_needle.rotation.z = 0.75
		set_process(false)
		return
	if LabTalksKit.distance(self) > 7.0:
		run(false)
		return
	for reel: Node3D in _reels:
		reel.rotation.y -= delta * 1.9
	_needle.rotation.z = lerpf(0.75, -0.6, randf_range(0.3, 0.8) if _voice.is_speaking() else 0.06)
	if _voice.is_speaking():
		return
	_gap -= delta
	if _gap <= 0.0:
		_next()


func _next() -> void:
	var entries := contents()
	if place >= entries.size():
		_come_to_the_end(entries)
		return
	var entry: Array = entries[place]
	place += 1
	var id := String(entry[0])
	var typist := _typist()
	if not id.is_empty():
		if typist != null:
			typist.write(WHO.get(id[0], "VOICE"), Voice.text_of("lab_talks/" + id))
		_voice.speak("lab_talks/" + id)
		return
	# The visitor. The words are what the typist makes of it.
	var words_heard := String(entry[1])
	if typist != null:
		typist.write("VISITOR", words_heard)
	sound("lab_talks_visitor_%d" % (1 + absi(words_heard.hash()) % 3), Vector3(0, 0.2, 0.1), -5.0 if close else -11.0)
	Captions.say(self, "VISITOR:  " + words_heard, 2.6)
	_gap = 2.3
	if close and tape == VISITOR and not _whispered:
		_whispered = true
		_gap = 2.8
		await get_tree().create_timer(2.6, false).timeout
		if playing:
			_voice.speak("lab_talks/o_headphones")


func _come_to_the_end(entries: Array) -> void:
	heard[tape] = int(heard.get(tape, 0)) + 1
	var interview := LabTalksInterview.of(self)
	var typist := _typist()
	run(false)
	sound("lab_talks_deck_key", Vector3(0, 0.1, 0.1), -8.0)
	if tape != VISITOR:
		return
	if entries.is_empty():
		Captions.say(self, "(Only the machine, waiting. The chair is through the door.)", 4.0)
	elif interview != null and interview.done:
		if typist != null:
			typist.write("VISITOR", "(Stands at the recorder. Has heard all of it.)")
	elif typist != null:
		typist.write("NOTE", "(The rest hasn't been said yet.)")


func _swap(player: Player) -> void:
	var hands := Hands.of(player)
	if playing:
		run(false)
	sound("lab_talks_thing_down", Vector3(0, 0.2, 0.1), -6.0, 0.8)
	if hands.item != null and String(hands.item.id).begins_with("lab_talks_tape:"):
		var next := String(hands.item.id).get_slice(":", 1)
		hands.discard()
		if not tape.is_empty():
			hands.take(hold(tape))
		tape = next
	elif not tape.is_empty():
		hands.take(hold(tape))
		tape = ""
	place = 0
	_show()


func _press(which: int) -> void:
	sound("lab_talks_deck_key", _keys[which].position, -7.0)
	create_tween().tween_property(_keys[which], "position:z", 0.122, 0.18).from(0.112)


func _show() -> void:
	for reel: Node3D in _reels:
		reel.visible = not tape.is_empty()
	_light.visible = playing
	_play.prompt = "Stop the tape" if playing else ("Play " + NAMES.get(tape, "the tape"))
	_play.enabled = not tape.is_empty()
	_label.visible = not tape.is_empty()
	if not tape.is_empty():
		_label.mesh = LabTalksKit.printed("t_" + tape, 0.055)
	_refresh()


func _refresh() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	if held != null and String(held.id).begins_with("lab_talks_tape:"):
		_spool.prompt = "Thread " + held.title
	else:
		_spool.prompt = "Take off " + NAMES.get(tape, "")
	_spool.enabled = not tape.is_empty() or _spool.prompt.begins_with("Thread")


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 10 == 0 and LabTalksKit.distance(self) < 3.0:
		_refresh()


func _typist() -> LabTalksTypist:
	return get_tree().get_first_node_in_group(LabTalksTypist.GROUP) as LabTalksTypist
