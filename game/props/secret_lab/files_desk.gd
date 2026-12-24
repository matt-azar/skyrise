class_name LabFilesDesk
extends Prop
## The colonel's desk. The red telephone rings when somebody comes in, and somebody from the
## Annex, long since at home, is on the other end. The bottom drawer on the left has eight
## small lamps, one for each stamp, and opens when they are all lit.

const CALLS: Array[String] = ["dell", "crane", "okafor", "rourke", "vail", "halasz", "tull"]
const RECEIVER := Vector3(0.0, 0.095, 0.0)
const PHONE := Vector3(0.6, 0.768, -0.2)
const OUT := 0.29
const LAST := 2 ## The bottom drawer on the left, for somebody sitting there.

var calls := 0
var lamp_on := true
var letter := 0
var is_told := false ## He has rung to say the drawer is open.
var is_unlocked := false
var is_ringing := false

var _lab: SecretLab
var _drawers: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _open: Array[bool] = [false, false, false, false, false, false]
var _inside: Array[Array] = [[], [], [], [], [], []]
var _pilots: Array[StandardMaterial3D] = []
var _receiver: Node3D
var _phone: Interactable
var _voice: Voice
var _bell: AudioStreamPlayer3D
var _next := ""
var _is_up := false
var _since := 0.0
var _rung := 0.0
var _has_rung := false
var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _shade: Interactable
var _spools: Array[Node3D] = []
var _tape: Voice
var _tape_use: Interactable
var _key: Node3D
var _key_use: Interactable
var _file: LabFilesFile


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	_make_phone()
	_make_lamp()
	_make_tape()
	var name_plate := LabFilesArt.new()
	name_plate.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0, 0.05)]), 0.34, Vector3(-0.22, 0.766, 0.36), "lab_files_walnut", Vector3(0, 90, 0))
	name_plate.text("LT. COL. A. TULL", 0.022, Vector3(-0.22, 0.79, 0.3765), "#d9b766 r0.4", "sign", Vector3(-31, 0, 0))
	part(name_plate.build(), Vector3.ZERO)
	for i: int in 6:
		_make_drawer(i)
	_fill()
	_show(true)
	set_process(false)
	_voice.said.connect(func(_line: String) -> void: _hang_up())
	_tape.said.connect(func(_line: String) -> void: _stop_tape())
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_start)


func _start() -> void:
	_lab = SecretLab.of(self)
	if _lab != null:
		_lab.stamped.connect(func(_id: String) -> void: _count(false))
		if _lab.is_restored:
			_count(true)
		else:
			_lab.restored.connect(_count.bind(true))
	var porch := LabFilesPorch.of(self)
	if porch != null:
		porch.turned.connect(func(on: bool) -> void:
			_next = "thanks" if on else "porch"
			_since = 3.0
			_has_rung = false)
	_listen()


## The telephone waits for somebody to be in the room, looking half the time is enough.
func _listen() -> void:
	while is_inside_tree():
		await get_tree().create_timer(0.5, false).timeout
		if not is_inside_tree():
			return
		var player := LabFilesKit.player_of(self)
		var here := player != null and global_position.distance_to(player.global_position) < 4.6 and player.global_position.x > 4.4 and player.global_position.z < 15.2
		_light.visible = lamp_on and player != null and global_position.distance_to(player.global_position) < 14.0
		if not here:
			if is_ringing:
				_ring(false)
			continue
		if is_ringing:
			_rung += 0.5
			if _rung > 30.0: # Whoever it was will try again.
				_ring(false)
				_since = 45.0
				_has_rung = false
		elif not _is_up and not _has_rung and (calls == 0 or not _next.is_empty()):
			_since -= 0.5
			if _since <= 0.0:
				_ring(true)


func _ring(on: bool) -> void:
	is_ringing = on
	_rung = 0.0
	if on:
		_has_rung = true
		_bell.play()
	else:
		_bell.stop()
	_show_phone()
	set_process(on or _is_up or _tape.is_speaking())


func _answer(_player: Player) -> void:
	if _is_up:
		_voice.quiet()
		_hang_up()
		return
	_ring(false)
	_has_rung = true
	_is_up = true
	sound("phone_lift", PHONE, -8.0)
	_lift(true)
	var who := _next
	_next = ""
	if who.is_empty():
		who = CALLS[calls % CALLS.size()]
		calls += 1
	_show_phone()
	await get_tree().create_timer(0.6, false).timeout
	if _is_up:
		_voice.speak("lab_files/phone_" + who)


func _hang_up() -> void:
	if not _is_up:
		return
	_is_up = false
	sound("phone_hang", PHONE, -8.0)
	_lift(false)
	_show_phone()


func _lift(up: bool) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_receiver, "position", PHONE + (RECEIVER if not up else Vector3(-0.02, 0.3, -0.08)), 0.35)
	tween.tween_property(_receiver, "rotation", Vector3(0, 0, 0) if not up else Vector3(0.5, 0.4, 1.1), 0.35)


func _show_phone() -> void:
	_phone.prompt = "Hang up" if _is_up else "Answer the telephone" if is_ringing else "Pick up the telephone"


func _process(delta: float) -> void:
	if is_ringing:
		_receiver.position = PHONE + RECEIVER + Vector3(0, 0.0015 * absf(sin(Time.get_ticks_msec() * 0.05)), 0)
	if _tape.is_speaking():
		for spool: Node3D in _spools:
			spool.rotation.y += delta * 2.4
	elif not is_ringing:
		set_process(false)


# The telephone, lamp and dictating machine


func _make_phone() -> void:
	var red := "#a5261c r0.22"
	var art := LabFilesArt.new()
	art.lathe([Vector2(0.0, 0.0), Vector2(0.105, 0.0), Vector2(0.108, 0.012), Vector2(0.07, 0.06), Vector2(0.05, 0.075), Vector2(0.0, 0.078)], Vector3.ZERO, red, Vector3(0, 45, 0), 28)
	art.cylinder(0.037, 0.006, Vector3(0, 0.0395, -0.0935), "#17130f r0.35", Vector3(-52, 0, 0), 28)
	art.cylinder(0.013, 0.007, Vector3(0, 0.04, -0.094), "#e4dfcd r0.4", Vector3(-52, 0, 0), 16)
	for i: int in 10: # No numbers. It only goes to one place.
		var a := TAU * i / 12
		art.cylinder(0.0055, 0.002, Vector3(0, 0.0395, -0.0935) + Basis(Vector3.RIGHT, deg_to_rad(-52.0)) * Vector3(sin(a) * 0.0265, 0.0035, cos(a) * 0.0265), "#e4dfcd r0.4", Vector3(-52, 0, 0), 10)
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(0.02, 0.03, 0.045), Vector3(side * 0.045, 0.082, 0.0), red)
	art.tube([Vector3(0.09, 0.015, 0.03), Vector3(0.14, 0.006, 0.06), Vector3(0.13, 0.006, 0.12), Vector3(0.05, 0.006, 0.16)], 0.004, "#5a1712 r0.6", 6)
	part(art.build(), PHONE)
	_receiver = pivot(PHONE + RECEIVER)
	var hand := LabFilesArt.new()
	hand.tube([Vector3(-0.085, 0.004, 0), Vector3(-0.05, 0.026, 0), Vector3(0.05, 0.026, 0), Vector3(0.085, 0.004, 0)], 0.0125, red, 12)
	for side: float in [-1.0, 1.0]:
		hand.cylinder(0.026, 0.028, Vector3(side * 0.088, -0.006, 0), red, Vector3(0, 0, side * 14.0), 20)
	part(hand.build(), Vector3.ZERO, _receiver)
	_phone = handle("", Vector3(0.24, 0.18, 0.22), PHONE + Vector3(0, 0.08, 0), _answer)
	_phone.name = "Telephone"
	_voice = Voice.add_to(self, PHONE + Vector3(0, 0.3, 0), 0.0)
	_voice.name = "Caller"
	_bell = loop("loop_lab_files_red", PHONE, -3.0, 16.0)
	_show_phone()


func _make_lamp() -> void:
	var at := Vector3(0.56, 0.768, 0.16)
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.2, 0.022, 0.13), 0.008, Vector3(0, 0.011, 0), "#b08d4a r0.3 m0.85")
	art.tube([Vector3(0, 0.02, 0.03), Vector3(0, 0.25, 0.035), Vector3(0, 0.33, 0.0), Vector3(0, 0.33, -0.03)], 0.008, "#b08d4a r0.3 m0.85", 10)
	art.prism(PackedVector2Array([Vector2(-0.065, 0.0), Vector2(-0.058, 0.03), Vector2(-0.028, 0.056), Vector2(0.028, 0.056), Vector2(0.058, 0.03), Vector2(0.065, 0.0)]), 0.27, Vector3(0, 0.29, -0.03), "#2f5a3e r0.15", Vector3(0, 90, 0))
	art.tube([Vector3(0.05, 0.29, -0.03), Vector3(0.05, 0.22, -0.03)], 0.0015, "#b08d4a r0.3 m0.85", 5)
	art.ball(Vector3.ONE * 0.011, Vector3(0.05, 0.216, -0.03), "#b08d4a r0.3 m0.85", Vector3.ZERO, 8)
	part(art.build(), at)
	_bulb = LabFilesKit.own_paint(box(Vector3(0.23, 0.004, 0.09), at + Vector3(0, 0.289, -0.03), "#ffe2b0"), Color("ffdca2"), 4.0)
	_light = lamp(at + Vector3(-0.05, 0.24, -0.08), Color("ffd9a0"), 0.7, 3.2)
	_shade = handle("", Vector3(0.3, 0.16, 0.16), at + Vector3(0, 0.29, -0.02), func(_player: Player) -> void:
		lamp_on = not lamp_on
		sound("lab_files_lamp", at, -8.0, 1.2)
		_show(false))
	_shade.name = "Lamp"


func _make_tape() -> void:
	var at := Vector3(-0.62, 0.766, -0.26)
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.28, 0.07, 0.22), 0.012, Vector3(0, 0.035, 0), "#7d7a68 r0.45 m0.2")
	art.box(Vector3(0.26, 0.003, 0.2), Vector3(0, 0.0715, 0), "#c9c2a8 r0.4 m0.3")
	art.tube([Vector3(-0.06, 0.082, 0.052), Vector3(0.0, 0.082, 0.07), Vector3(0.06, 0.082, 0.052)], 0.0012, "#3a2618 r0.4", 4)
	art.box(Vector3(0.05, 0.02, 0.025), Vector3(0, 0.08, 0.07), "#26241f r0.4")
	for i: int in 3:
		art.box(Vector3(0.022, 0.01, 0.022), Vector3(-0.04 + i * 0.04, 0.076, -0.082), ["#e4dfcd r0.4", "#a5261c r0.4", "#e4dfcd r0.4"][i])
	art.text("DICTATION", 0.012, Vector3(0, 0.04, -0.1112), "#e4dfcd r0.6", "sign", Vector3(0, 180, 0))
	part(art.build(), at)
	for side: float in [-1.0, 1.0]:
		var spool := pivot(at + Vector3(side * 0.066, 0.083, 0.0))
		var reel := LabFilesArt.new()
		reel.cylinder(0.054, 0.002, Vector3(0, -0.006, 0), "#b4b8b9 r0.3 m0.7", Vector3.ZERO, 24)
		reel.cylinder(0.046 if side < 0.0 else 0.024, 0.009, Vector3.ZERO, "#3a2618 r0.4", Vector3.ZERO, 24)
		reel.box(Vector3(0.09, 0.0015, 0.012), Vector3(0, 0.0055, 0), "#b4b8b9 r0.3 m0.7")
		reel.box(Vector3(0.012, 0.0015, 0.09), Vector3(0, 0.0055, 0), "#b4b8b9 r0.3 m0.7")
		part(reel.build(), Vector3.ZERO, spool)
		_spools.append(spool)
	_tape = Voice.add_to(self, at + Vector3(0, 0.1, 0), -3.0)
	_tape.name = "Tape"
	_tape_use = handle("Play his dictation", Vector3(0.3, 0.12, 0.24), at + Vector3(0, 0.06, 0), func(_player: Player) -> void:
		if _tape.is_speaking():
			_tape.quiet()
			_stop_tape()
			return
		sound("lab_files_lamp", at, -10.0, 0.8)
		_tape.speak("lab_files/letter_%d" % (letter + 1))
		letter = (letter + 1) % 3
		_tape_use.prompt = "Stop the tape"
		set_process(true))
	_tape_use.name = "Dictation"


func _stop_tape() -> void:
	sound("lab_files_lamp", Vector3(-0.62, 0.8, -0.26), -10.0, 0.7)
	_tape_use.prompt = "Play his dictation"


# The drawers: 0 to 2 are on the left of whoever sits there, 3 to 5 on the right


func _make_drawer(i: int) -> void:
	var side := 1.0 if i < 3 else -1.0
	var y := [0.495, 0.29, 0.085][i % 3] as float
	var slide := pivot(Vector3(side * 0.575, y, -0.375))
	_drawers.append(slide)
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.405, 0.195, 0.02), 0.004, Vector3(0, 0.1, 0), "lab_files_walnut")
	art.box(Vector3(0.37, 0.008, 0.29), Vector3(0, 0.02, 0.15), "#6b4a2e r0.7")
	art.box(Vector3(0.37, 0.11, 0.008), Vector3(0, 0.075, 0.292), "#6b4a2e r0.7")
	for k: float in [-1.0, 1.0]:
		art.box(Vector3(0.008, 0.11, 0.29), Vector3(k * 0.185, 0.075, 0.15), "#6b4a2e r0.7")
	if i != LAST:
		art.tube([Vector3(-0.045, 0.105, -0.01), Vector3(-0.04, 0.095, -0.026), Vector3(0.04, 0.095, -0.026), Vector3(0.045, 0.105, -0.01)], 0.005, "#b08d4a r0.3 m0.85", 6)
	else:
		art.rounded(Vector3(0.22, 0.075, 0.004), 0.002, Vector3(0, 0.105, -0.011), "#b08d4a r0.35 m0.85")
		art.text("V", 0.034, Vector3(0, 0.12, -0.0137), "#26241f r0.5", "sign", Vector3(0, 180, 0))
	part(art.build(), Vector3.ZERO, slide)
	if i == LAST:
		for k: int in SecretLab.STAMPS.size():
			var x := 0.077 - k * 0.022
			_pilots.append(LabFilesKit.own_paint(ball(0.0052, Vector3(x, 0.082, -0.0145), "#3a2c18", slide), Color("5a4424"), 0.0))
	var pull := handle("", Vector3(0.39, 0.18, 0.05), Vector3(0, 0.1, -0.01), _pull.bind(i), slide)
	pull.name = "Drawer%d" % (i + 1)
	_pulls.append(pull)


func _fill() -> void:
	var paper := func(i: int, text: String, at: Vector3, turn: float) -> void:
		var made := LabFilesKit.document(text, at, _drawers[i], turn)
		_inside[i].append(made)
	paper.call(0, "diary", Vector3(0.05, 0.05, 0.15), PI)
	paper.call(1, "letters", Vector3(0.0, 0.05, 0.15), PI / 2)
	var things := LabFilesArt.new()
	things.rounded(Vector3(0.155, 0.022, 0.215), 0.004, Vector3(0.05, 0.036, 0.15), "#5a2a20 r0.5")
	part(things.build(), Vector3.ZERO, _drawers[0])
	var pile := LabFilesArt.new()
	for k: int in 8:
		pile.box(Vector3(0.27, 0.003, 0.2), Vector3(0.0, 0.026 + k * 0.003, 0.15), ["#ece6d4 r0.9", "#e2dac2 r0.9"][k % 2], Vector3(0, (k * 41) % 7 - 3, 0))
	part(pile.build(), Vector3.ZERO, _drawers[1])
	# Peppermints
	var tin := LabFilesArt.new()
	tin.lathe([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.03), Vector2(0.057, 0.03), Vector2(0.056, 0.006), Vector2(0.0, 0.006)], Vector3(0.05, 0.026, 0.14), "#7f9a92 r0.35 m0.5", Vector3.ZERO, 24)
	for k: int in 12:
		tin.cylinder(0.011, 0.006, Vector3(0.05 + cos(k * 2.4) * 0.011 * sqrt(k) * 1.1, 0.036 + 0.005 * (k % 3), 0.14 + sin(k * 2.4) * 0.011 * sqrt(k) * 1.1), "#f4f0e4 r0.6", Vector3(k * 7 % 20, 0, 0), 12)
	part(tin.build(), Vector3.ZERO, _drawers[3])
	_put(3, "Have a peppermint", Vector3(0.13, 0.08, 0.13), Vector3(0.05, 0.06, 0.14), func(player: Player) -> void:
		sound("bite", Vector3(-0.5, 0.8, -0.5), -12.0, 1.4)
		Facts.announce(&"device_used", "ate:lab_peppermint")
		Captions.say(player, "Peppermint. It tastes like a waiting room, in a good way.")).name = "Mints"
	# One candle
	var candle := LabFilesArt.new()
	candle.rounded(Vector3(0.1, 0.02, 0.05), 0.003, Vector3(-0.09, 0.035, 0.17), "#b8862c r0.6")
	candle.text("40 CANDLES", 0.011, Vector3(-0.09, 0.0457, 0.17), "#26241f r0.6", "sign", Vector3(-90, 180, 0))
	part(candle.build(), Vector3.ZERO, _drawers[4])
	_put(4, "Take a candle", Vector3(0.12, 0.07, 0.08), Vector3(-0.09, 0.05, 0.17), _take_candle).name = "Candles"
	# A small bell, for the next one who sits here
	var bell := LabFilesArt.new()
	bell.lathe([Vector2(0.03, 0.0), Vector2(0.031, 0.003), Vector2(0.02, 0.022), Vector2(0.013, 0.036), Vector2(0.0, 0.04)], Vector3(0.06, 0.026, 0.14), "#b08d4a r0.25 m0.9", Vector3.ZERO, 20)
	bell.lathe([Vector2(0.006, 0.0), Vector2(0.005, 0.02), Vector2(0.009, 0.034), Vector2(0.0, 0.042)], Vector3(0.06, 0.064, 0.14), "#17130f r0.4", Vector3.ZERO, 12)
	bell.box(Vector3(0.1, 0.001, 0.05), Vector3(-0.08, 0.026, 0.13), "#ece6d4 r0.9", Vector3(0, 9, 0))
	bell.text("RING FOR PIE", 0.0115, Vector3(-0.08, 0.0272, 0.13), "#25356b r0.8", "hand", Vector3(-90, 189, 0))
	part(bell.build(), Vector3.ZERO, _drawers[5])
	_put(5, "Ring the bell", Vector3(0.08, 0.1, 0.08), Vector3(0.06, 0.07, 0.14), func(player: Player) -> void:
		sound("desk_bell", Vector3(-0.5, 0.4, -0.5), -8.0, 1.5)
		Captions.say(player, "Somewhere past the canteen, a very small answer.")).name = "Bell"
	# The last drawer
	_file = LabFilesFile.new()
	_file.text = "lab_files/visitor_file"
	_file.name = "File"
	_file.position = Vector3(0.0, 0.05, 0.15)
	_file.rotation.y = PI / 2
	_file.scale = Vector3.ONE * 0.95
	_drawers[LAST].add_child(_file)
	_inside[LAST].append(_file)
	var folder := LabFilesArt.new()
	folder.box(Vector3(0.31, 0.012, 0.225), Vector3(0.0, 0.036, 0.15), "#c9ae74 r0.9")
	folder.box(Vector3(0.012, 0.012, 0.07), Vector3(-0.158, 0.036, 0.1), "#c9ae74 r0.9")
	part(folder.build(), Vector3.ZERO, _drawers[LAST])
	_key = pivot(Vector3(0.13, 0.055, 0.225), _drawers[LAST])
	_key.rotation.y = 0.5
	part(_key_shape().build(), Vector3.ZERO, _key)
	_key_use = _put(LAST, "Take the key", Vector3(0.1, 0.05, 0.09), Vector3(0.13, 0.075, 0.23), func(player: Player) -> void:
		if Hands.has(self, "lab_files_key"):
			return
		var held := LabFilesKit.held(&"lab_files_key", "The key to the Annex", _key_shape(), Vector3(0.1, 0.02, 0.05), "Look at the tag")
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.5, 0.0)), Vector3(0.12, -0.13, -0.3))
		held.on_use = func(by: Player) -> void:
			Captions.say(by, "\"ANNEX. Front door. Come back any time.\"")
		sound("freight_key", Vector3(0.6, 0.3, -0.6), -8.0)
		Hands.of(player).take(held)
		if _lab != null:
			_lab.memory["files_key"] = true
		_show(false))
	_key_use.name = "Key"


func _put(i: int, prompt: String, size: Vector3, at: Vector3, action: Callable) -> Interactable:
	var made := handle(prompt, size, at, action, _drawers[i])
	_inside[i].append(made)
	return made


static func _key_shape() -> LabFilesArt:
	var art := LabFilesArt.new()
	var brass := "#c09a4a r0.25 m0.9"
	art.lathe([Vector2(0.007, -0.002), Vector2(0.014, -0.002), Vector2(0.014, 0.002), Vector2(0.007, 0.002)], Vector3(-0.03, 0.004, 0), brass, Vector3.ZERO, 20)
	art.cylinder(0.003, 0.055, Vector3(0.012, 0.004, 0), brass, Vector3(0, 0, 90), 10)
	art.box(Vector3(0.004, 0.003, 0.012), Vector3(0.034, 0.004, 0.007), brass)
	art.box(Vector3(0.004, 0.003, 0.009), Vector3(0.026, 0.004, 0.006), brass)
	art.tube([Vector3(-0.042, 0.004, 0), Vector3(-0.055, 0.003, 0.008), Vector3(-0.05, 0.002, 0.02)], 0.0008, "#a02c22 r0.8", 4)
	art.box(Vector3(0.052, 0.0012, 0.026), Vector3(-0.03, 0.001, 0.033), "#e6dcc0 r0.9")
	art.text("ANNEX", 0.0095, Vector3(-0.03, 0.002, 0.029), "#26241f r0.8", "typed", Vector3(-90, 0, 0))
	art.text("Front door", 0.007, Vector3(-0.03, 0.002, 0.039), "#26241f r0.8", "typed", Vector3(-90, 0, 0))
	return art


func _take_candle(player: Player) -> void:
	var made := func(lit: bool) -> Mesh:
		var art := LabFilesArt.new()
		art.cylinder(0.0035, 0.07, Vector3(0, 0.035, 0), "#e8dcc4 r0.6", Vector3.ZERO, 10)
		for i: int in 6:
			art.cylinder(0.0037, 0.003, Vector3(0, 0.008 + i * 0.011, 0), "#a5261c r0.6", Vector3(0, 0, 18), 10)
		art.cylinder(0.0006, 0.008, Vector3(0, 0.073, 0), "#26241f r0.9", Vector3.ZERO, 5)
		if lit:
			art.lathe([Vector2(0.0, 0.0), Vector2(0.0045, 0.006), Vector2(0.003, 0.014), Vector2(0.0, 0.024)], Vector3(0, 0.074, 0), "#ffc860 g5", Vector3.ZERO, 10)
		return art.build()
	var held := Held.new(&"lab_files_candle", "Birthday candle", Vector3(0.02, 0.08, 0.02))
	var body := MeshInstance3D.new()
	body.mesh = made.call(false)
	held.add_child(body)
	held.verb = "Light it"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.1, -0.13, -0.3))
	held.on_use = func(by: Player) -> void:
		var lit := not bool(held.data.get("lit", false))
		held.data.lit = lit
		held.verb = "Blow it out" if lit else "Light it"
		body.mesh = made.call(lit)
		Sounds.play(by, "hotel_match" if lit else "lab_files_breath", Vector3.ZERO, -10.0)
		Captions.say(by, "Fifteen years, on one candle." if lit else "You make a wish. It has probably been noted.")
		Hands.of(by).describe()
	Hands.of(player).take(held)


func _pull(_player: Player, i: int) -> void:
	if i == LAST and not is_unlocked:
		sound("lab_files_stuck", _drawers[i].position, -8.0, 1.2)
		var count := _lab.stamps().size() if _lab != null else 0
		Captions.say(self, "Locked. It has eight small lamps, and %s." % ("none are lit" if count == 0 else "one is lit" if count == 1 else "%d are lit" % count))
		return
	_open[i] = not _open[i]
	if _open[i]: # The ones above it would be in the way.
		for k: int in range(i / 3 * 3, i / 3 * 3 + 3):
			if k != i:
				_open[k] = false
	sound("lab_files_last_drawer" if i == LAST and _open[i] else "drawer_open" if _open[i] else "drawer_close", _drawers[i].position, -6.0)
	if i == LAST and _open[i]:
		_file.write()
	_show(false)


## Lights a lamp for each stamp. The last one frees the lock.
func _count(quietly: bool) -> void:
	var stamps := _lab.stamps().size()
	for i: int in _pilots.size():
		var on := i < stamps
		_pilots[i].albedo_color = Color("ffc860") if on else Color("5a4424")
		_pilots[i].emission = Color("ffb648")
		_pilots[i].emission_energy_multiplier = 3.0 if on else 0.0
	if not _lab.is_cleared():
		return
	if not is_unlocked:
		is_unlocked = true
		if not quietly or not is_told:
			_open[LAST] = true
			sound("lab_files_last_drawer", _drawers[LAST].position, -2.0)
	if not is_told:
		is_told = true
		_next = "cleared"
		_since = 2.5
		_has_rung = false
	_show(quietly)


func _show(instant: bool) -> void:
	for i: int in 6:
		var to := -0.375 - (OUT if _open[i] else 0.0)
		if instant:
			_drawers[i].position.z = to
		else:
			create_tween().tween_property(_drawers[i], "position:z", to, 0.45).set_trans(Tween.TRANS_SINE)
		_pulls[i].prompt = "Close the drawer" if _open[i] else "Open the last drawer" if i == LAST else "Open the drawer"
		for thing: Interactable in _inside[i]:
			LabFilesKit.allow(thing, _open[i])
			if thing is Document:
				thing.visible = _open[i]
	_bulb.emission_energy_multiplier = 4.0 if lamp_on else 0.0
	_light.visible = lamp_on
	_shade.prompt = "Turn off the lamp" if lamp_on else "Turn on the lamp"
	var gone := is_inside_tree() and Hands.has(self, "lab_files_key")
	_key.visible = not gone
	if gone:
		LabFilesKit.allow(_key_use, false)


func capture() -> Variant:
	return {"calls": calls, "lamp": lamp_on, "letter": letter, "told": is_told, "unlocked": is_unlocked, "open": _open}


func restore(state: Variant) -> void:
	calls = int(state.calls)
	lamp_on = bool(state.lamp)
	letter = int(state.letter)
	is_told = bool(state.told)
	is_unlocked = bool(state.unlocked)
	_open.assign(state.open)
	_show(true)
