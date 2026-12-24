class_name CasinoNeonOldSign
extends Prop
## The first sign of the Desert Comet, from beside the highway. Four things are wrong with it:
## a dead transformer, a missing O, a flasher set in the wrong order, and a wire cut under a
## bird's nest. They can be mended in any order, and the big switch shows what is still wrong.

const GROUP := &"casino_neon_signs"
const LETTERS := "COMET"
const O_AT := Vector3(-0.84, 2.225, 0.09)
const NEST_AT := Vector3(2.1, 3.33, -0.09)
const NEST_HOME := Vector3(0.35, 4.36, -0.07)
const DRUM := Vector3(0.2, 0.5, 0.0)
const CAM := 0.062
const SPARE := "casino_neon_transformer"
const STAR := 1 << 6
const DESERT := 1 << 5
const ORDER: Array[int] = [2, 0, 4, 1, 5, 3]

var has_transformer := false
var o_piece: Dictionary = {}
var cams: Array[int] = ORDER.duplicate() ## When each contact closes, counting from 0.
var nest_moved := false
var wire := 0.0 ## 1 is a sound joint.
var on := false
var door_open := false

var _glass := CasinoNeonLook.Glass.new()
var _bulbs: Array[CasinoBulbs] = []
var _o: CasinoNeonPiece
var _o_handle: Interactable
var _door: Node3D
var _door_handle: Interactable
var _iron: Node3D
var _iron_handle: Interactable
var _dead: MeshInstance3D
var _drum: Node3D
var _tabs: Array[Node3D] = []
var _numbers: Array[Label3D] = []
var _pilots: Array[MeshInstance3D] = []
var _flasher: PropStation
var _chosen := 0
var _mark: MeshInstance3D
var _ladder: PropStation
var _nest: Node3D
var _ends: Array[Node3D] = []
var _tape: MeshInstance3D
var _switch: Node3D
var _hum: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _wash: ShaderMaterial
var _moths: MultiMeshInstance3D
var _board: Label3D
var _run := 0 ## Counts shows, so that an older one stops.
var _turning := false
var _beat: Timer
var _step := 0


func _ready() -> void:
	add_to_group(GROUP)
	var data: Dictionary = CasinoNeonLook.data().signs["old_sign"]
	for tube_data: Dictionary in data.tubes:
		_glass.add(CasinoNeonLook.line_of(tube_data.points), tube_data.z, Color(String(tube_data.gas)), int(tube_data.mask), 0.0, 0.035, 0.013, 0.17)
	_glass.build(self)
	for row: Dictionary in data.bulbs:
		var places := PackedVector3Array()
		for point: Vector2 in CasinoNeonLook.line_of(row.points):
			places.append(Vector3(point.x, point.y, row.z))
		_bulbs.append(CasinoBulbs.at(self, places, Color(String(row.color)), 0.0, 0.024))
	_wash = CasinoNeonLook.wash(self, Vector3(0, 0.036, 1.6), Vector2(7.0, 5.0), Color("ff9a50"))
	_board = words("OPEN UNTIL IT COMES BACK", 0.15, Vector3(0, 1.255, 0.003), Color("3a1a16"), "sign")
	_board.shaded = true
	_build_o()
	_build_box()
	_build_nest()
	_build_switch()
	_beat = Timer.new()
	_beat.wait_time = 0.14
	_beat.timeout.connect(_on_beat)
	add_child(_beat)
	remember()
	_show()


func faults() -> int:
	return int(not has_transformer) + int(o_piece.is_empty()) + int(not _in_order()) + int(wire < 1.0)


func _in_order() -> bool:
	for i: int in cams.size():
		if cams[i] != i:
			return false
	return true


# --- The missing O

func _build_o() -> void:
	_o_handle = handle("Look at the O", Vector3(0.7, 0.7, 0.14), O_AT, func(player: Player) -> void:
		if not o_piece.is_empty():
			Captions.say(self, "It fits as if it had never been away.", 3.0)
			return
		if Hands.has(self, "casino_neon_tube:letter_o"):
			o_piece = CasinoNeonPiece.carried(self)
			Hands.of(player).discard()
			sound("casino_neon_hang", O_AT)
			Captions.say(self, "Two clips, two wires. The O is home." if faults() > 0 else "The O is home. That's everything.", 4.0)
			_show()
		elif Hands.has(self, "casino_neon_tube"):
			Captions.say(self, "Handsome. But the hole is the shape of an O.", 3.5)
		else:
			Captions.say(self, "The clips are here, and the paint. The glass O is gone. There's a pattern for it in the workshop, or a spare on the rack.", 6.0))


# --- The service box: the transformer and the flasher

func _build_box() -> void:
	_door = pivot(Vector3(-0.46, 0.0, 0.3))
	rounded(Vector3(0.92, 0.74, 0.02), 0.008, Vector3(0.46, 0.5, 0), "#1d5a5e r0.6 m0.3", _door)
	box(Vector3(0.03, 0.12, 0.03), Vector3(0.86, 0.5, 0.02), "#8b8579 r0.4 m0.6", _door)
	var plate := words("SERVICE\nH. PICKETT ONLY", 0.055, Vector3(0.46, 0.55, 0.012), Color("d8c9a0"), "sign_light", _door)
	plate.shaded = true
	_door_handle = handle("Open the service box", Vector3(0.92, 0.74, 0.05), Vector3(0.46, 0.5, 0.0), func(_player: Player) -> void:
		door_open = not door_open
		sound("casino_neon_hinge", _door.position)
		var swing := create_tween()
		swing.tween_property(_door, "rotation:y", -2.0 if door_open else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		_label(), _door)
	_iron = pivot(Vector3(-0.27, 0.2, 0.03))
	_transformer(_iron, "#30363c r0.5 m0.3")
	_dead = part(Shapes.sphere(Vector3(0.24, 0.16, 0.02), Blocks.material("#120d0a r0.95")), Vector3(0, 0.16, 0.107), _iron)
	_iron_handle = handle("Pull the dead transformer", Vector3(0.36, 0.42, 0.2), Vector3(-0.27, 0.38, 0.1), _use_transformer)
	# The flasher: a drum with six brass tabs, each closing a contact once a turn.
	_drum = pivot(DRUM)
	var body := cylinder(0.075, 0.46, Vector3.ZERO, "#7a4a24 r0.5", _drum)
	body.rotation.z = PI / 2.0
	for i: int in 6:
		var x := (i - 2.5) * 0.07
		var ring := pivot(Vector3(x, 0, 0), _drum)
		box(Vector3(0.036, 0.022, 0.05), Vector3(0, 0, CAM + 0.02), "#c99a3a r0.3 m0.7", ring)
		var number := words("1", 0.036, Vector3(0, 0, CAM + 0.047), Color("201408"), "sign", ring)
		_numbers.append(number)
		_tabs.append(ring)
		box(Vector3(0.012, 0.09, 0.012), DRUM + Vector3(x, 0.13, 0.05), "#b0a894 r0.35 m0.7")
		var pilot := part(Shapes.sphere(Vector3.ONE * 0.034, null, 10), DRUM + Vector3(x, 0.22, 0.09))
		_pilots.append(pilot)
		words((LETTERS + "*")[i], 0.036, DRUM + Vector3(x, 0.265, 0.09), Color("e8dcb4"), "sign")
	box(Vector3(0.46, 0.13, 0.02), DRUM + Vector3(0, 0.235, 0.07), "#2a2622 r0.7")
	_mark = part(Shapes.prism(PackedVector2Array([Vector2(-0.016, -0.024), Vector2(0.016, -0.024), Vector2(0, 0.0)]), 0.004, Blocks.material("#ffd27a g2")), DRUM)
	_mark.visible = false
	_flasher = station("Set the flasher", "A and D: choose a contact.  W and S: turn its brass tab.  Space: run the drum", Vector3(0.5, 0.42, 0.16), DRUM + Vector3(0, 0.08, 0.14),
			DRUM + Vector3(0, 0.36, 0.72), DRUM + Vector3(0, 0.1, 0.0))
	_flasher.field_of_view = 50.0
	_flasher.began.connect(func() -> void:
		_mark.visible = true
		_place_tabs()
		Captions.say(self, "Six contacts, one drum. The lamps should come on from left to right.", 5.0))
	_flasher.finished.connect(func() -> void: _mark.visible = false)
	_flasher.pressed.connect(_on_flasher)


func _transformer(parent: Node3D, paint: String) -> void:
	rounded(Vector3(0.34, 0.32, 0.2), 0.02, Vector3(0, 0.16, 0), paint, parent)
	for x: float in [-0.11, 0.11]:
		cylinder(0.026, 0.07, Vector3(x, 0.35, 0), "#d9d2c0 r0.3", parent)


func _use_transformer(player: Player) -> void:
	if has_transformer:
		Captions.say(self, "Fifteen thousand volts, and very polite about it.", 3.5)
	elif _iron.visible:
		_iron.visible = false
		sound("casino_neon_heave", _iron.position)
		Captions.say(self, "Burned out, sometime in a hot July. There are good ones on Hob's shelf.", 5.0)
		_label()
	elif Hands.has(self, SPARE):
		Hands.of(player).discard()
		has_transformer = true
		sound("casino_neon_heave", _iron.position, 0.0, 0.9)
		Captions.say(self, "It drops onto its bolts and gives a small hum, like someone about to speak.", 4.5)
		_show()
	else:
		Captions.say(self, "Four bolts and no transformer. Hob kept spares on the shelf in the workshop.", 4.5)


func _on_flasher(event: InputEvent) -> void:
	if _turning:
		return
	var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var turn := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
	if across != 0:
		_chosen = posmod(_chosen + across, 6)
		sound("casino_neon_tick", DRUM, -10.0)
		_place_tabs()
	elif turn != 0:
		cams[_chosen] = posmod(cams[_chosen] + turn, 6)
		sound("casino_neon_tick", DRUM, -4.0, 0.8 + cams[_chosen] * 0.06)
		_place_tabs()
	elif event.is_action_pressed(&"fire"):
		run_drum()


## One slow turn, with the pilot lamps showing what closes when.
func run_drum() -> void:
	if _turning:
		return
	_turning = true
	for moment: int in 6:
		sound("casino_neon_relay", DRUM, -8.0, 0.95 + moment * 0.03)
		for i: int in 6:
			if cams[i] == moment:
				_light_pilot(i, true)
		var swing := create_tween()
		swing.tween_property(_drum, "rotation:x", TAU * (moment + 1) / 6.0, 0.3)
		await get_tree().create_timer(0.38, false).timeout
		if not is_inside_tree():
			return
	_drum.rotation.x = 0.0
	Captions.say(self, "Left to right, and then the star. That's it." if _in_order() else "Not yet. Each tab's number says when its lamp comes on.", 4.0)
	await get_tree().create_timer(0.9, false).timeout
	for i: int in 6:
		_light_pilot(i, false)
	_turning = false


func _light_pilot(i: int, lit: bool) -> void:
	_pilots[i].material_override = Blocks.material("#ff6a3a g2.4" if lit else "#4a1a12 r0.2")


func _place_tabs() -> void:
	for i: int in 6:
		_tabs[i].rotation.x = 0.0
		_numbers[i].text = str(cams[i] + 1)
		_light_pilot(i, false)
	_mark.position = DRUM + Vector3((_chosen - 2.5) * 0.07, -0.05, 0.115)


# --- The nest and the wire, up the ladder

func _build_nest() -> void:
	_nest = pivot(NEST_AT)
	var twigs := SurfaceTool.new()
	twigs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	for i: int in 46:
		var turn := luck.randf() * TAU
		var far := luck.randf_range(0.07, 0.125)
		var from := Vector3(cos(turn) * far, luck.randf_range(0.0, 0.075), sin(turn) * far * 0.8)
		var onward := turn + luck.randf_range(0.7, 1.5)
		var to := Vector3(cos(onward) * far * 1.1, luck.randf_range(0.005, 0.085), sin(onward) * far * 0.85)
		twigs.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([from, (from + to) * 0.56, to]), 0.0035, null, 4)), 0, Transform3D.IDENTITY)
	twigs.set_material(Blocks.material("#6b5636 r0.95"))
	part(twigs.commit(), Vector3.ZERO, _nest)
	for i: int in 3:
		part(Shapes.sphere(Vector3(0.036, 0.046, 0.036), Blocks.material("#a9c8c0 r0.5"), 12), Vector3(-0.035 + i * 0.033, 0.045, 0.012 * (i % 2)), _nest).rotation.z = 0.5 * i
	# The wire under it.
	rounded(Vector3(0.15, 0.11, 0.05), 0.01, Vector3(2.08, 3.18, 0.02), "#4c463d r0.7 m0.3")
	for side: float in [-1.0, 1.0]:
		var end := pivot(Vector3(2.08, 3.27, 0.03))
		tube([Vector3(side * 0.2, 0.0, 0), Vector3(side * 0.11, 0.012, 0.01), Vector3(side * 0.045, 0.01 * side, 0.012)], 0.007, "#1f1c1a r0.6", end)
		tube([Vector3(side * 0.045, 0.01 * side, 0.012), Vector3(side * 0.012, 0.014 * side, 0.014)], 0.0045, "#c9793a r0.3 m0.8", end)
		_ends.append(end)
	_tape = part(Shapes.sphere(Vector3(0.1, 0.026, 0.026), Blocks.material("#c9b037 r0.6"), 10), Vector3(2.08, 3.28, 0.042))
	_ladder = station("Climb the ladder", "", Vector3(0.7, 1.9, 0.4), Vector3(2.12, 1.15, 0.62), Vector3(2.2, 3.72, 0.86), Vector3(2.02, 3.24, 0.0))
	_ladder.field_of_view = 56.0
	_ladder.began.connect(func() -> void:
		sound("casino_neon_ladder", Vector3(2.1, 1.5, 0.5))
		_ladder_words())
	_ladder.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not nest_moved:
			move_nest())
	_ladder.finished.connect(set_process.bind(false))


func _ladder_words() -> void:
	if not nest_moved:
		_ladder.say_hint("Space: lift the nest, gently")
		Captions.say(self, "A nest, on the warmest part of the sign. Three eggs, and nobody home.", 4.0)
	elif wire < 1.0:
		_ladder.say_hint("Hold Space: twist the wires together")
		set_process(true)
	else:
		_ladder.say_hint("Esc: climb down")
		Captions.say(self, "From up here the yard looks like a town at night.", 4.0)


func move_nest() -> void:
	nest_moved = true
	sound("casino_neon_nest", NEST_AT)
	var lift := create_tween()
	lift.tween_property(_nest, "position", NEST_AT + Vector3(-0.3, 0.55, 0.45), 0.7).set_trans(Tween.TRANS_SINE)
	lift.tween_property(_nest, "position", NEST_HOME, 0.9).set_trans(Tween.TRANS_SINE)
	Captions.say(self, "Up onto the comet's tail, where nothing will move it. There's a cut wire underneath.", 5.0)
	_ladder.say_hint("Hold Space: twist the wires together")
	set_process(true)


func _process(delta: float) -> void:
	if _ladder == null or not _ladder.in_use() or not nest_moved or wire >= 1.0:
		return
	if _ladder.is_held():
		var before := floori(wire * 5.0)
		wire = minf(wire + delta / 1.8, 1.0)
		if floori(wire * 5.0) != before:
			sound("casino_neon_tick", NEST_AT, -6.0, 0.9 + wire * 0.3)
		_place_wire()
		if wire >= 1.0:
			sound("casino_neon_set", NEST_AT)
			Captions.say(self, "Twisted, capped and taped. Somebody chewed through it, a long time ago.", 4.5)
			_ladder.say_hint("Esc: climb down")
			set_process(false)


func _place_wire() -> void:
	for i: int in 2:
		_ends[i].rotation.x = wire * TAU * 3.0
		_ends[i].position.x = 2.08 + (0.012 if i == 0 else -0.012) * wire
	_tape.visible = wire >= 1.0


# --- The switch, and the moment

func _build_switch() -> void:
	var at := Vector3(-1.45, 1.32, -0.1)
	rounded(Vector3(0.24, 0.34, 0.09), 0.015, at, "#a5281c r0.5")
	words("MAIN", 0.05, at + Vector3(0, 0.125, 0.047), Color("f0e4c4"), "sign")
	_switch = pivot(at + Vector3(0, -0.06, 0.055))
	for x: float in [-0.05, 0.05]:
		box(Vector3(0.014, 0.15, 0.012), Vector3(x, 0.075, 0.01), "#c9793a r0.3 m0.8", _switch)
	box(Vector3(0.15, 0.03, 0.03), Vector3(0, 0.155, 0.01), "#17130f r0.4", _switch)
	handle("Throw the main switch", Vector3(0.3, 0.42, 0.16), at + Vector3(0, 0, 0.06), func(_player: Player) -> void: throw())


func throw() -> void:
	sound("casino_neon_main", Vector3(-1.45, 1.3, 0))
	if on:
		on = false
		_run += 1
		_show()
		Captions.say(self, "The yard goes quiet. It will come on again whenever you like.", 3.5)
		return
	if faults() == 0:
		on = true
		light_up()
	else:
		_try()


## Shows what still works, and says what doesn't.
func _try() -> void:
	_run += 1
	var mine := _run
	_switch.rotation.x = 0.0
	if not has_transformer:
		Captions.say(self, "Not even a hum. The power stops at the service box." if not _iron.visible else "Not even a hum. Something in the service box is dead.", 5.0)
		await get_tree().create_timer(0.9, false).timeout
	else:
		var word := "The letters are fine. Nothing gets past them to the star. Have a look up the ladder."
		if o_piece.is_empty():
			word = "It jumps at the gap where the O should be, and gives up."
		elif not _in_order():
			word = "It spells something, but not that. The flasher in the service box is out of order."
		Captions.say(self, word, 6.0)
		var lit := 0
		for moment: int in 5:
			for i: int in 5:
				if cams[i] == moment:
					lit |= 1 << i
			_glass.show_groups(lit)
			_glass.power(1.0)
			if _o != null:
				_o.power(1.0 if lit & 2 else 0.0)
			sound("casino_neon_relay", Vector3(0, 2.2, 0), -4.0)
			await get_tree().create_timer(0.4, false).timeout
			if mine != _run or not is_inside_tree():
				return
		sound("casino_neon_off", Vector3(0, 2.2, 0))
		await get_tree().create_timer(0.5, false).timeout
	if mine == _run and is_inside_tree():
		_show()


## One letter at a time, then the name, the star, and the tail.
func light_up() -> void:
	_run += 1
	var mine := _run
	_show()
	_glass.show_groups(0)
	_glass.power(1.0)
	_beat.stop()
	for row: CasinoBulbs in _bulbs:
		row.dim(0.0)
	if _o != null:
		_o.power(0.0)
	_wash.set_shader_parameter(&"power", 0.0)
	_lamp_on(0.0)
	var lit := 0
	await get_tree().create_timer(1.1, false).timeout
	for i: int in 7:
		if mine != _run or not is_inside_tree():
			return
		lit |= 1 << i
		_glass.show_groups(lit)
		if i == 1 and _o != null:
			_o.strike()
		get_tree().call_group(GROUP, &"dip")
		sound("casino_neon_relay", Vector3((i - 2) * 0.8, 2.3, 0), 0.0, 0.9 + i * 0.05)
		_wash.set_shader_parameter(&"power", (i + 1) / 7.0)
		_lamp_on((i + 1) / 7.0)
		await get_tree().create_timer(0.62 if i < 4 else 1.0, false).timeout
	if mine != _run or not is_inside_tree():
		return
	sound("casino_neon_comet", Vector3(0, 3.8, 0.2), 3.0)
	_start_tail()
	Captions.say(self, "You could see it from forty miles out. People said it looked like something coming home.", 6.5)
	Casino.win(self, "neon")


func _start_tail() -> void:
	for row: CasinoBulbs in _bulbs:
		row.dim(1.0)
		row.chase(4.0)
	_step = 0
	_moths.visible = true
	_beat.start()
	_on_beat()


func _on_beat() -> void:
	_step += 1
	# Three quarters of the tail is lit, and the dark quarter runs away from the star.
	var tail := 0
	for i: int in 4:
		if (i + _step) % 4 != 0:
			tail |= 1 << (7 + i)
	_glass.show_groups(0x7F | tail)


func _lamp_on(power: float) -> void:
	if _lamp == null:
		_lamp = lamp(Vector3(0, 2.4, 1.5), Color("ff9a5c"), 0.0, 7.5)
	_lamp.visible = power > 0.0
	_lamp.light_energy = 1.7 * power


## Other signs sag when this one comes on. It doesn't mind them.
func dip() -> void:
	pass


# --- Keeping the look in step with the state

func _show() -> void:
	if _o != null:
		_o.queue_free()
		_o = null
	if not o_piece.is_empty():
		_o = CasinoNeonPiece.new(o_piece)
		_o.position = O_AT
		_o.scale = Vector3(0.36 / maxf(_o.extent.x, 0.05), 0.47 / maxf(_o.extent.y, 0.05), 1.0)
		add_child(_o)
		(_o.get_node(^"Frame") as Node3D).visible = false # The sign holds it now.
		_o.power(1.0 if on else 0.0)
	_iron.visible = has_transformer or _iron.visible
	_dead.visible = not has_transformer
	_door.rotation.y = -2.0 if door_open else 0.0
	_nest.position = NEST_HOME if nest_moved else NEST_AT
	_switch.rotation.x = 0.0 if on else 1.9
	_place_wire()
	_place_tabs()
	_glass.power(1.0 if on else 0.0)
	if _moths == null:
		_moths = CasinoNeonLook.moths(self, Vector3(-0.2, 2.9, 0.55), 11)
	(get_node(^"Wash") as Node3D).visible = on
	_wash.set_shader_parameter(&"power", 1.0 if on else 0.0)
	if on:
		_start_tail()
		_lamp_on(1.0)
		if _hum == null:
			_hum = loop("loop_casino_neon_buzz", Vector3(0, 2.2, 0.2), -14.0, 9.0)
			_hum.pitch_scale = 0.9
		_hum.play()
	else:
		_beat.stop()
		_moths.visible = false
		if _lamp != null:
			_lamp.visible = false
		if _hum != null:
			_hum.stop()
		for row: CasinoBulbs in _bulbs:
			row.dim(0.0)
	_label()


func _label() -> void:
	_door_handle.prompt = "Close the service box" if door_open else "Open the service box"
	_iron_handle.prompt = "Look at the transformer" if has_transformer else "Pull the dead transformer" if _iron.visible else "Fit a transformer"
	_o_handle.prompt = "Look at the O" if not o_piece.is_empty() else "Fit the missing O"


func capture() -> Dictionary:
	return {"transformer": has_transformer, "pulled": not _iron.visible, "o": o_piece.duplicate(true), "cams": Array(cams), "nest": nest_moved, "wire": wire, "on": on, "door": door_open}


func restore(state: Dictionary) -> void:
	_run += 1
	has_transformer = bool(state.get("transformer", false))
	_iron.visible = not bool(state.get("pulled", false))
	o_piece = (state.get("o", {}) as Dictionary).duplicate(true)
	var kept: Array = state.get("cams", ORDER)
	for i: int in 6:
		cams[i] = clampi(int(kept[i]) if i < kept.size() else ORDER[i], 0, 5)
	nest_moved = bool(state.get("nest", false))
	wire = float(state.get("wire", 0.0))
	on = bool(state.get("on", false)) and faults() == 0
	door_open = bool(state.get("door", false))
	_show()
