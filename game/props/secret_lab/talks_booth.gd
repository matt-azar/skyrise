class_name LabTalksBooth
extends Prop
## The observers' desk, under the glass: switches for the lamp and the speaker in the
## other room, headphones, a stopwatch, an ashtray and a low red lamp. It faces the
## observers (+Z), who look past it.

const GROUP := &"lab_talks_booth"
const TOP := 0.745
const PANEL := Vector3(0.0, TOP, -0.06)

var hears := false
var wearing := false
var glow := true
var times := 0

var _levers: Array[Node3D] = []
var _lights: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _room: AudioStreamPlayer3D
var _wait := 8.0
var _phones: Node3D
var _phones_handle: Interactable
var _hand: Node3D
var _watch: Interactable
var _running := false
var _seconds := 0.0
var _lamp: OmniLight3D
var _bulb: MeshInstance3D
var _pipe: Node3D


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_make_panel()
	_make_phones()
	_make_watch()
	_make_lamp()
	_make_ashtray()
	_room = loop("loop_lab_talks_room", Vector3(0.36, TOP + 0.1, -0.1), -12.0, 6.0)
	_show()
	FloorManager.when_complete(func() -> void:
		var pendant := _pendant()
		if pendant != null:
			pendant.changed.connect(func(_lit: bool) -> void: _show())
		_show())


func capture() -> Variant:
	return {"hears": hears, "glow": glow, "times": times}


func restore(state: Variant) -> void:
	hears = bool(state.get("hears", false))
	glow = bool(state.get("glow", true))
	times = int(state.get("times", 0))
	_show()


func _pendant() -> LabTalksPendant:
	return get_tree().get_first_node_in_group(LabTalksPendant.GROUP) as LabTalksPendant if is_inside_tree() else null


func _make_panel() -> void:
	var slope := Transform3D(Basis(Vector3.RIGHT, -0.5), PANEL + Vector3(0, 0.052, 0.03))
	var parts: Array = [[LabTalksKit.soft(Vector3(0.52, 0.17, 0.02), 0.006, LabTalksKit.SAND), slope], [LabTalksKit.box(Vector3(0.5, 0.1, 0.09), "#8d8067 r0.5"), PANEL + Vector3(0, 0.05, -0.04)]]
	var names: Array[String] = ["room_lamp", "room_speaker", "power"]
	for i: int in 3:
		var x := (i - 1) * 0.17
		parts.append([LabTalksKit.printed(names[i], 0.022), slope * LabTalksKit.at(x, -0.05, 0.0112)])
		parts.append([LabTalksKit.pipe(0.02, 0.006, "chrome", 12), slope * LabTalksKit.at(x, 0.0, 0.013, Vector3(PI / 2.0, 0, 0))])
		var hinge := pivot((slope * LabTalksKit.at(x, 0.0, 0.012)).origin)
		hinge.basis = slope.basis
		var turning := pivot(Vector3.ZERO, hinge)
		part(LabTalksKit.lever(), Vector3.ZERO, turning)
		_levers.append(turning)
		_lights.append(part(LabTalksKit.ball(Vector3.ONE * 0.014, "#4a3412 r0.3", 8), (slope * LabTalksKit.at(x, 0.05, 0.012)).origin))
		_handles.append(handle("", Vector3(0.15, 0.13, 0.12), (slope * LabTalksKit.at(x, 0.0, 0.03)).origin, _flip.bind(i)))
	for x: float in [-0.245, 0.245]:
		for y: float in [-0.07, 0.07]:
			parts.append([LabTalksKit.pipe(0.01, 0.003, LabTalksKit.STEEL, 8), slope * LabTalksKit.at(x, y, 0.011, Vector3(PI / 2.0, 0, 0))])
	# The small speaker for the other room.
	var speaker := Vector3(0.4, TOP, -0.08)
	parts.append([LabTalksKit.soft(Vector3(0.2, 0.17, 0.13), 0.012, LabTalksKit.STONE), speaker + Vector3(0, 0.085, 0)])
	parts.append([LabTalksKit.pipe(0.13, 0.004, "#35322b r0.95", 20), LabTalksKit.at(speaker.x, speaker.y + 0.09, speaker.z + 0.066, Vector3(PI / 2.0, 0, 0))])
	for i: int in 6:
		parts.append([LabTalksKit.box(Vector3(0.14, 0.004, 0.005), LabTalksKit.ALUMINUM), speaker + Vector3(0, 0.04 + i * 0.02, 0.0685)])
	part(LabTalksKit.join(parts), Vector3.ZERO)


func _flip(_player: Player, which: int) -> void:
	sound("lab_talks_switch", PANEL, -8.0, 1.0 + which * 0.05)
	match which:
		0:
			var pendant := _pendant()
			if pendant != null:
				pendant.switch(not pendant.lit)
		1:
			hears = not hears
			_wait = 7.0
			if hears:
				Captions.say(self, "(The other room. A clock, and somebody not saying anything.)", 3.0)
		2:
			glow = not glow
	_show()


func _show() -> void:
	var pendant := _pendant()
	var states: Array[bool] = [pendant != null and pendant.lit, hears, glow]
	var prompts: Array[Array] = [["Light the lamp in there", "Put out the lamp in there"], ["Listen to the other room", "Stop listening"], ["Light the desk lamp", "Put out the desk lamp"]]
	for i: int in 3:
		_levers[i].rotation.x = -0.4 if states[i] else 0.4
		_lights[i].mesh.surface_set_material(0, Blocks.material("#ffb347 g2" if states[i] else "#4a3412 r0.3"))
		_handles[i].prompt = prompts[i][1 if states[i] else 0]
	_lamp.visible = glow
	_bulb.mesh.surface_set_material(0, Blocks.material("#ff6a4a g2.2" if glow else "#6a2c20 r0.3"))
	if hears and not _room.playing and is_inside_tree():
		_room.play()
	elif not hears:
		_room.stop()


func _make_phones() -> void:
	var hook := Vector3(-0.42, TOP, -0.12)
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.05, 0], [0.05, 0.01], [0.012, 0.016], [0.008, 0.2], [0, 0.205]], LabTalksKit.STEEL, 16), hook], [LabTalksKit.soft(Vector3(0.05, 0.016, 0.05), 0.006, LabTalksKit.BAKELITE), hook + Vector3(0, 0.205, 0)]]), Vector3.ZERO)
	_phones = pivot(hook + Vector3(0, 0.215, 0))
	var band: Array[Vector3] = []
	for i: int in 13:
		var turn := PI * i / 12.0
		band.append(Vector3(cos(turn) * 0.078, sin(turn) * 0.07 - 0.068, 0))
	var parts: Array = [[LabTalksKit.tube(band, 0.004, "chrome"), Transform3D.IDENTITY]]
	for side: float in [-1.0, 1.0]:
		parts.append([LabTalksKit.lathe([[0, 0], [0.034, 0], [0.036, 0.012], [0.03, 0.026], [0, 0.03]], LabTalksKit.BAKELITE, 18), LabTalksKit.at(side * 0.062, -0.09, 0, Vector3(0, 0, side * -PI / 2.0))])
	parts.append([LabTalksKit.tube([Vector3(0.085, -0.12, 0), Vector3(0.1, -0.19, 0.02), Vector3(0.06, -0.211, 0.05), Vector3(-0.05, -0.211, 0.06)], 0.0025, LabTalksKit.RUBBER, 6), Transform3D.IDENTITY])
	part(LabTalksKit.join(parts), Vector3.ZERO, _phones)
	_phones_handle = handle("Put on the headphones", Vector3(0.2, 0.24, 0.14), hook + Vector3(0, 0.12, 0), func(_player: Player) -> void: wear(not wearing))


func wear(now: bool) -> void:
	wearing = now
	_phones.visible = not now
	_phones_handle.prompt = "Hang up the headphones" if now else "Put on the headphones"
	sound("lab_talks_thing_down", _phones.position, -8.0, 0.8 if now else 1.0)
	var recorder := get_tree().get_first_node_in_group(LabTalksRecorder.GROUP) as LabTalksRecorder
	if recorder != null:
		recorder.set_close(now)


func _make_watch() -> void:
	var at := Vector3(-0.72, TOP, 0.1)
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.03, 0], [0.034, 0.005], [0.034, 0.013], [0.029, 0.016], [0, 0.016]], "chrome", 24), Vector3.ZERO],
		[LabTalksKit.printed("stopwatch", 0.054), LabTalksKit.at(0, 0.0165, 0, Vector3(-PI / 2.0, 0, 0))],
		[LabTalksKit.pipe(0.009, 0.012, "chrome", 10), LabTalksKit.at(0, 0.008, -0.04, Vector3(PI / 2.0, 0, 0))],
		[LabTalksKit.lathe([[0.008, -0.0015], [0.011, -0.0015], [0.011, 0.0015], [0.008, 0.0015], [0.008, -0.0015]], "chrome", 14), Vector3(0, 0.008, -0.055)]]), at)
	_hand = pivot(at + Vector3(0, 0.0175, 0))
	part(LabTalksKit.box(Vector3(0.0012, 0.0006, 0.024), "#a03028 r0.5"), Vector3(0, 0, -0.009), _hand)
	_watch = handle("Start the stopwatch", Vector3(0.12, 0.08, 0.13), at + Vector3(0, 0.02, 0), func(_player: Player) -> void:
		sound("lab_talks_stopwatch", at, -8.0)
		_running = not _running
		if _running:
			_seconds = 0.0
		else:
			times += 1
			Captions.say(self, "%.1f seconds. %s" % [_seconds, "Nobody spoke." if _seconds > 9.95 else "Not quite ten."], 3.0)
		_watch.prompt = "Stop the stopwatch" if _running else "Start the stopwatch")


func _make_lamp() -> void:
	var at := Vector3(0.68, TOP, -0.1)
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.07, 0], [0.068, 0.014], [0.02, 0.024], [0, 0.025]], LabTalksKit.DARK, 20), at],
		[LabTalksKit.tube([at + Vector3(0, 0.02, 0), at + Vector3(0.01, 0.13, -0.02), at + Vector3(0, 0.22, 0.0), at + Vector3(-0.03, 0.25, 0.07)], 0.006, "chrome"), Transform3D.IDENTITY],
		[LabTalksKit.lathe([[0.06, 0], [0.05, 0.035], [0.02, 0.06], [0, 0.062]], LabTalksKit.DARK, 18), Transform3D(Basis(Vector3.RIGHT, 0.5), at + Vector3(-0.034, 0.215, 0.09))]]), Vector3.ZERO)
	_bulb = part(LabTalksKit.ball(Vector3(0.034, 0.03, 0.034), "#ff6a4a g2.2", 10), at + Vector3(-0.034, 0.22, 0.09))
	_lamp = lamp(at + Vector3(-0.03, 0.17, 0.1), Color("ff9a78"), 0.5, 1.9)


func _make_ashtray() -> void:
	var at := Vector3(-0.95, TOP, 0.05)
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.058, 0], [0.066, 0.024], [0.058, 0.024], [0.05, 0.009], [0, 0.008]], "#5d6f62 r0.15", 22), at], [LabTalksKit.lathe([[0, 0], [0.03, 0.002], [0, 0.006]], "#8b8880 r1", 9), at + Vector3(0.012, 0.008, 0.01)]]), Vector3.ZERO)
	_pipe = pivot(at + Vector3(0.045, 0.026, 0))
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, -0.012], [0.013, -0.008], [0.016, 0.004], [0.015, 0.024], [0.01, 0.024], [0.009, 0.006], [0, 0.004]], "walnut", 14), Vector3(-0.03, 0.004, 0)],
		[LabTalksKit.tube([Vector3(-0.02, 0.0, 0), Vector3(0.02, 0.006, 0), Vector3(0.07, 0.016, 0)], 0.0045, LabTalksKit.BAKELITE, 8), Transform3D.IDENTITY]]), Vector3.ZERO, _pipe)
	handle("Knock out the pipe", Vector3(0.2, 0.1, 0.15), at + Vector3(0.02, 0.04, 0), func(_player: Player) -> void:
		var tap := create_tween()
		for i: int in 3:
			tap.tween_property(_pipe, "rotation:z", 0.35, 0.08)
			tap.tween_property(_pipe, "rotation:z", 0.0, 0.07)
			tap.tween_callback(func() -> void: sound("lab_talks_ash", at, -10.0, randf_range(0.95, 1.05)))
		Captions.say(self, "Still warm.", 1.6))


func _process(delta: float) -> void:
	if _running:
		_seconds += delta
		_hand.rotation.y = -TAU * _seconds / 60.0
		if LabTalksKit.distance(self) > 9.0:
			_running = false
			_watch.prompt = "Start the stopwatch"
	if wearing and LabTalksKit.distance(self) > 2.6:
		wear(false)
	if not hears:
		return
	var near := LabTalksKit.distance(self) < 6.0
	if _room.playing != near:
		if near:
			_room.play()
		else:
			_room.stop()
	if near:
		_wait -= delta
		if _wait <= 0.0: # Nobody is in there. The chair creaks all the same.
			_wait = randf_range(9.0, 21.0)
			sound("lab_talks_creak", _room.position, -14.0, randf_range(0.9, 1.1))
