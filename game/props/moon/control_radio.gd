class_name MoonControlRadio
extends Prop
## Peg's receiver, with the key nobody is to press. Signals sit at fixed places
## on the dial and run on their own time. The afternoon's landing goes round on
## her tape; what comes from the Earth is only as clear as the dish hears it.
##
## The two NASA recordings are real. Their words are written out as they were said.

const FRONT := 0.17
const DIAL := Vector3(-0.17, 1.01, FRONT + 0.004)
const DIAL_SIZE := Vector2(0.58, 0.29)
const HUB := Vector3(-0.17, 0.885, FRONT + 0.012)
const NEEDLE := 0.235
const SPAN := 1.22 # Radians either side of upright.
const SWEEP := 9.0 # Dial marks a second.
const NEAR := 8.0
const DELAY := 2.6 # There and back.
const REST := 3.0
const HINT := "[A] [D]  Tune     [Shift]  Slowly"
const SIGNALS: Array[Dictionary] = [
	{"id": "loop", "at": 11.0, "lines": ["loop_1", "loop_2"]},
	{"id": "dance", "at": 27.0, "stream": "res://art/music/radio/three_oclock_1922.ogg", "earth": true, "loud": -7.0,
		"words": [[1.0, "(A dance band, a long way down.)"], [70.0, "(They are still playing it.)"]]},
	{"id": "beacon", "at": 43.0, "lines": ["beacon_1", "beacon_2"]},
	{"id": "landing", "at": 61.0, "stream": "res://art/sounds/moon_control_landing.ogg", "words": [
		[0.0, "(Peg's tape. Seventeen minutes past three, this afternoon.)"], [2.2, "Sixty seconds."], [4.6, "Down two and a half."], [8.4, "Forward. Forward. Good."],
		[13.2, "Forty feet, down two and a half. Picking up some dust."], [17.6, "Thirty feet, two and a half down."], [22.0, "Four forward. Four forward. Drifting to the right a little."],
		[27.8, "Thirty seconds."], [36.2, "Contact light."], [40.0, "Okay. Engine stop."], [53.6, "We copy you down, Eagle."], [57.4, "Houston, Tranquility Base here."], [61.3, "The Eagle has landed."],
		[63.0, "Roger, Tranquility. We copy you on the ground."], [66.1, "You got a bunch of guys about to turn blue. We're breathing again. Thanks a lot."]]},
	{"id": "step", "at": 79.0, "stream": "res://art/sounds/moon_control_first_step.ogg", "earth": true, "words": [
		[2.6, "I'm at the foot of the ladder."], [6.0, "The LM footpads are only depressed in the surface about one or two inches,"], [15.4, "although the surface appears to be very, very fine grained as you get close to it."],
		[23.0, "It's almost like a powder. Down there, it's very fine."], [39.9, "I'm going to step off the LM now."], [50.4, "That's one small step for man,"], [54.0, "one giant leap for mankind."],
		[73.6, "The surface is fine and powdery. I can pick it up loosely with my toe."], [84.4, "It does adhere in fine layers, like powdered charcoal, to the sole and sides of my boots."],
		[97.4, "I only go in a small fraction of an inch, maybe an eighth of an inch,"], [103.2, "but I can see the footprints of my boots and the treads in the fine, sandy particles."]]},
]

## Where the needle stands, from 0 to 100.
var tuned := 58.6
## The signal nearest the needle, and how clear it is.
var signal_id := ""
var clarity := 0.0
var sent := 0
var is_open := false

var net: MoonControl

var _station: PropStation
var _static: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _carrier: AudioStreamPlayer3D
var _signal: AudioStreamPlayer3D
var _answer: Voice
var _needle: Node3D
var _knob: Node3D
var _meter: MoonControlMeter
var _guard: Node3D
var _key: Interactable
var _button: MeshInstance3D
var _on_air: MeshInstance3D
var _reels: Array[Node3D] = []
var _clock := 0.0
var _playing := ""
var _said := -1
var _held := 0.0
var _is_sending := false


func _ready() -> void:
	remember()
	BackRoomArt.add(self, Vector2i(1000, 500), DIAL_SIZE, DIAL, _paint_dial, 0.55)
	_needle = pivot(HUB)
	box(Vector3(0.003, NEEDLE, 0.002), Vector3(0, NEEDLE / 2.0, 0), "#d2571e r0.4 g0.4", _needle)
	_knob = pivot(Vector3(-0.17, 0.845, FRONT))
	_turning(_knob, 0.052)
	_meter = MoonControlMeter.add(self, self, "SIGNAL", Vector3(0.24, 1.06, FRONT + 0.004), 0.058)
	words("STILLWATER  RECEIVER  NO. 1", 0.014, Vector3(-0.17, 1.172, FRONT + 0.006), Color("2a2d2e"), "sign")
	for i: int in 2: # The tape deck beside it.
		var reel := pivot(Vector3(0.62 + i * 0.27, 1.02, FRONT - 0.002))
		cylinder(0.115, 0.008, Vector3(0, 0, 0.004), "#b4b9bb r0.38 m0.75", reel).rotation.x = PI / 2.0
		cylinder(0.092 if i == 0 else 0.066, 0.012, Vector3(0, 0, 0.014), "#4a2f22 r0.5", reel).rotation.x = PI / 2.0
		for k: int in 3:
			var hole := pivot(Vector3(0, 0, 0.0215), reel)
			hole.rotation.z = TAU * k / 3.0
			rounded(Vector3(0.03, 0.085, 0.003), 0.0014, Vector3(0, 0.062, 0), "#dfe2dc r0.4 m0.4", hole)
		cylinder(0.021, 0.028, Vector3(0, 0, 0.014), "#dfe2dc r0.4 m0.4", reel).rotation.x = PI / 2.0
		_reels.append(reel)
	box(Vector3(0.22, 0.0022, 0.012), Vector3(0.755, 0.86, FRONT + 0.012), "#4a2f22 r0.5")
	words("3:17 PM. do NOT tape over this. - Peg", 0.024, Vector3(0.755, 0.805, FRONT + 0.008), Color("25356b"), "hand")
	_make_key()
	_static = loop("loop_radio_static", DIAL, -60.0, NEAR)
	_whistle = loop("loop_radio_whistle", DIAL, -60.0, NEAR)
	_carrier = loop("loop_moon_control_carrier", DIAL, -10.0, NEAR)
	_signal = loop("loop_radio_static", DIAL, -60.0, NEAR)
	_signal.name = "Signal"
	_answer = Voice.add_to(self, DIAL)
	_station = station("Tune the radio", HINT, Vector3(0.86, 0.5, 0.1), Vector3(-0.02, 0.98, FRONT + 0.02), Vector3(-0.05, 1.1, 0.8), Vector3(-0.05, 0.98, FRONT))
	_place_needle()
	FloorManager.when_complete(func() -> void: net = MoonControl.of(self))


func capture() -> Variant:
	return {"tuned": tuned, "sent": sent}


func restore(state: Variant) -> void:
	tuned = float(state.get("tuned", tuned))
	sent = int(state.get("sent", 0))
	_place_needle()


## Lifts the guard, and then does what the notice says not to.
func use_key() -> void:
	if not is_open:
		is_open = true
		sound("moon_control_detent", _guard.position, -4.0)
		create_tween().tween_property(_guard, "rotation:x", -1.9, 0.18)
		_key.prompt = "Press the transmit key"
		return
	if _is_sending:
		return
	_is_sending = true
	sent += 1
	sound("moon_control_key", _guard.position)
	_button.position.y -= 0.008
	_on_air.mesh.surface_set_material(0, Blocks.material("#ff3018 g3"))
	_carrier.play()
	Captions.say(self, "You are on the air. You can't think of anything." if sent == 1 else "You are on the air again.")
	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_callback(func() -> void:
		_carrier.stop()
		_button.position.y += 0.008
		_on_air.mesh.surface_set_material(0, Blocks.material("#4a1a12 r0.35"))
		sound("moon_control_key", _guard.position, -6.0, 1.2))
	tween.tween_interval(DELAY) # As long as it takes.
	tween.tween_callback(_be_answered)
	tween.tween_interval(5.5)
	tween.tween_callback(func() -> void:
		_is_sending = false
		is_open = false
		_key.prompt = "Lift the guard"
		create_tween().tween_property(_guard, "rotation:x", 0.0, 0.25)
		sound("moon_control_detent", _guard.position, -8.0))


func _be_answered() -> void:
	sound("moon_control_tone", DIAL)
	var paper := get_tree().get_first_node_in_group(MoonControlTeletype.GROUP) as MoonControlTeletype
	if sent == 1:
		_answer.speak("moon_control/houston_1")
		get_tree().create_timer(3.9).timeout.connect(func() -> void:
			if is_inside_tree():
				_answer.speak("moon_control/houston_2")
				if paper != null:
					paper.receive("not_heard"))
	elif sent == 2:
		_answer.speak("moon_control/houston_3")
	else: # Only the two notes, and somebody breathing out through the nose.
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if is_inside_tree():
				sound("moon_control_tone", DIAL, 0.0, 0.94))
		Captions.say(self, "Two short tones. They sound amused.")
	MoonBase.enter(self, "transmission")
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"transmission", {"id": "key", "times": sent})


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var awake := player != null and player.global_position.distance_to(global_position) < NEAR
	if _static.playing != awake:
		_static.playing = awake
	if not awake:
		if _signal.playing or _whistle.playing:
			_signal.stop()
			_whistle.stop()
			_playing = ""
		clarity = 0.0
		return
	_clock += delta
	for i: int in 2:
		_reels[i].rotation.z -= delta * (1.1 + i * 0.35)
	if _station.in_use():
		var turn := _station.stick().x
		if not is_zero_approx(turn):
			tuned = clampf(tuned + turn * SWEEP * (0.2 if Input.is_action_pressed(&"sprint") else 1.0) * delta, 0.0, 100.0)
			_place_needle()
	_listen(delta)


func _listen(delta: float) -> void:
	const WIDE := 3.4
	var nearest := SIGNALS[0]
	for one: Dictionary in SIGNALS:
		if absf(tuned - one.at) < absf(tuned - nearest.at):
			nearest = one
	var ratio := absf(tuned - nearest.at) / WIDE
	signal_id = nearest.id if ratio < 1.0 else ""
	var there := ratio < 1.0 and _run(nearest)
	var best := 1.0
	if nearest.get("earth", false):
		best = lerpf(0.42, 1.0, net.hearing() if net != null else 1.0)
	var goal := smoothstep(1.0, 0.22, ratio) * best * (0.93 + 0.07 * sin(_clock * 0.8)) if there else 0.0
	clarity = lerpf(clarity, goal, 1.0 - exp(-12.0 * delta))
	if not there and clarity < 0.02 and _signal.playing:
		_signal.stop()
		_playing = ""
	var loud := 0.0 if _station.in_use() else -10.0
	if _is_sending:
		loud -= 14.0
	_signal.volume_db = linear_to_db(maxf(clarity, 0.0001)) + loud + 3.0 + float(nearest.get("loud", 0.0))
	_static.volume_db = linear_to_db(0.03 + 0.5 * (1.0 - 0.93 * clarity)) + loud - 8.0
	var whistling := ratio < 1.5 and ratio > 0.1
	if _whistle.playing != whistling:
		_whistle.playing = whistling
	if whistling:
		_whistle.pitch_scale = clampf(ratio * 2.6, 0.08, 5.0)
		_whistle.volume_db = linear_to_db(0.10 * smoothstep(0.1, 0.4, ratio) * smoothstep(1.5, 0.9, ratio) + 0.0001) + loud
	_meter.point(clarity * 0.95 + 0.012 * sin(_clock * 11.0))
	if _station.in_use() and clarity > 0.6 and signal_id in ["landing", "step"]:
		_held += delta
		if _held > 4.0:
			MoonBase.enter(self, "radio")


## Keeps a signal's program where it should be by now. False while it rests.
func _run(one: Dictionary) -> bool:
	var pieces: Array = one.get("lines", [""])
	var streams: Array[AudioStream] = []
	var total := 0.0
	for piece: String in pieces:
		var path: String = one.stream if one.has("stream") else Voice.RECORDINGS + "moon_control/%s.ogg" % piece
		streams.append(load(path) as AudioStream if ResourceLoader.exists(path) else null)
		total += (streams[-1].get_length() if streams[-1] != null else 6.0) + REST
	var at := fposmod(_clock, total)
	for i: int in pieces.size():
		var length := (streams[i].get_length() if streams[i] != null else 6.0) + REST
		if at >= length:
			at -= length
			continue
		if at > length - REST:
			return false
		var id := "%s %d" % [one.id, i]
		if _playing != id:
			_playing = id
			_said = -1
			_signal.stop()
			_signal.stream = streams[i]
			if streams[i] != null:
				_signal.play(at)
		var lines: Array = one.words if one.has("words") else [[0.0, Voice.text_of("moon_control/" + String(pieces[i]))]]
		_caption(lines, at, length - REST)
		return true
	return false


func _caption(lines: Array, at: float, end: float) -> void:
	if clarity < 0.4 or not _station.in_use():
		return
	for i: int in range(lines.size() - 1, -1, -1):
		if at >= lines[i][0]:
			if _said != i:
				_said = i
				var until: float = lines[i + 1][0] if i + 1 < lines.size() else end
				Captions.say(self, lines[i][1], clampf(until - at, 1.4, 7.0 if lines.size() > 1 else 14.0))
			return


func _place_needle() -> void:
	_needle.rotation.z = lerpf(SPAN, -SPAN, tuned / 100.0)
	_knob.rotation.z = -tuned / 100.0 * TAU * 4.0


func _turning(knob: Node3D, radius: float) -> void:
	cylinder(radius * 1.12, 0.008, Vector3(0, 0, 0.004), "#b4b9bb r0.38 m0.75", knob).rotation.x = PI / 2.0
	cylinder(radius, 0.034, Vector3(0, 0, 0.02), "#2a2d2e r0.6", knob).rotation.x = PI / 2.0
	for i: int in 14:
		var rib := pivot(Vector3(0, 0, 0.02), knob)
		rib.rotation.z = TAU * i / 14.0
		box(Vector3(0.006, 0.006, 0.033), Vector3(0, radius, 0), "#2a2d2e r0.6", rib)
	cylinder(radius * 0.66, 0.002, Vector3(0, 0, 0.038), "#b4b9bb r0.38 m0.75", knob).rotation.x = PI / 2.0
	box(Vector3(0.005, radius * 0.5, 0.003), Vector3(0, radius * 0.72, 0.0385), "#d2571e r0.5", knob)


func _make_key() -> void:
	var at := Vector3(-0.72, 0.745, 0.26)
	rounded(Vector3(0.17, 0.05, 0.17), 0.012, at + Vector3(0, 0.025, 0), "#4f6256 r0.55")
	_button = cylinder(0.03, 0.03, at + Vector3(0, 0.06, 0.01), "#c22a1a r0.35")
	_guard = pivot(at + Vector3(0, 0.05, -0.05))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.006, 0.04, 0.11), Vector3(side * 0.045, 0.025, 0.055), "#d2571e r0.5", _guard)
	box(Vector3(0.096, 0.006, 0.11), Vector3(0, 0.046, 0.055), "#d2571e r0.5", _guard)
	box(Vector3(0.096, 0.046, 0.006), Vector3(0, 0.024, 0.11), "#d2571e r0.5", _guard)
	_on_air = ball(0.013, at + Vector3(0.058, 0.053, -0.05), "#4a1a12 r0.35")
	_key = handle("Lift the guard", Vector3(0.18, 0.16, 0.18), at + Vector3(0, 0.07, 0), func(_who: Player) -> void: use_key())
	_key.name = "Key"
	# The notice leans on the wall behind it.
	var card := pivot(Vector3(-0.72, 0.86, 0.1))
	card.rotation.x = -0.16
	box(Vector3(0.23, 0.18, 0.004), Vector3.ZERO, "#e8e2d0 r0.9", card)
	words("TRANSMIT", 0.026, Vector3(0, 0.06, 0.003), Color("c22a1a"), "sign", card)
	words("Do not press this.\nNot today. Not even\nto say well done.", 0.0225, Vector3(0, -0.012, 0.003), Color("26241f"), "typed", card)
	words("- L.B.", 0.026, Vector3(0.07, -0.07, 0.003), Color("25356b"), "hand", card)


func _paint_dial(canvas: Control) -> void:
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("e9dfbd"))
	var hub := Vector2(size.x / 2.0, size.y / 2.0 + (DIAL.y - HUB.y) / DIAL_SIZE.y * size.y)
	var per := size.x / DIAL_SIZE.x
	var ink := Color("2a2d2e")
	for i: int in 101:
		var way := Vector2.UP.rotated(lerpf(-SPAN, SPAN, i / 100.0))
		var long := 34.0 if i % 10 == 0 else (22.0 if i % 5 == 0 else 13.0)
		canvas.draw_line(hub + way * 0.215 * per, hub + way * (0.215 * per + long), ink, 4.0 if i % 10 == 0 else 2.0, true)
		if i % 10 == 0:
			BackRoomArt.write(canvas, str(i), hub + way * (0.215 * per + 58), 30, ink)
	canvas.draw_arc(hub, 0.215 * per, -PI / 2.0 - SPAN, -PI / 2.0 + SPAN, 80, ink, 3.0, true)
	for note: Array in [[11, "us"], [27, "nice"], [43, "Theo's??"], [61, "TAPE"], [79, "them!"]]: # Peg's pencil.
		var way := Vector2.UP.rotated(lerpf(-SPAN, SPAN, note[0] / 100.0))
		BackRoomArt.write(canvas, note[1], hub + way * 0.176 * per, 34, Color("a03028"), "hand")
	BackRoomArt.write(canvas, "MEGACYCLES", hub - Vector2(0, 0.10 * per), 24, ink)
