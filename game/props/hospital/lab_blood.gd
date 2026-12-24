class_name HospitalLabBlood
extends Prop
## Typing blood on a porcelain plate. Two drops of serum, two drops of a sample, and
## a gentle rocking: grains on the A side mean A, on the B side B. The night's list
## has ten names. Ivy's does not do what blood does. The origin is on the bench top.

const TYPES: Array[String] = ["A", "B", "AB", "O"]
const ABOUT: Dictionary[String, String] = {
	"A": "A. Steady, and good with lists",
	"B": "B. Warm hands, probably",
	"AB": "AB. Takes from everybody, thanks them all",
	"O": "O. Goes with everything",
}
const WELLS: Array[Vector3] = [Vector3(-0.075, 0.058, 0.07), Vector3(0.075, 0.058, 0.07)]
const SERUM: Array[Color] = [Color("7fa6ee"), Color("f0d060")]
const BOTTLES: Array[Vector3] = [Vector3(-0.25, 0.0, 0.06), Vector3(0.25, 0.0, 0.06)]
const RACK := Vector3(-0.03, 0.0, -0.16)
const GAP := 0.056
const STAND := Vector3(0, 0.0, 0.215)
const IVY := "ivy"
const VISITOR := "visitor"
const ROCKED := 5.5 # How much rocking mixes a plate.

enum Step { CHOOSE, DROPS, ROCK, READ }

var ids: Array[String] = []
var done: Dictionary = {}
var chosen := 0
var step := Step.CHOOSE
var serum: Array[bool] = [false, false]
var has_blood := false
var rocked := 0.0
## What Ivy's plate shows, one more each time.
var counted := 39

var _station: PropStation
var _tubes: Array[Node3D] = []
var _plate: Node3D
var _looks: Array[ShaderMaterial] = []
var _bottles: Array[Node3D] = []
var _drop: MeshInstance3D
var _label: Label3D
var _results: Label3D
var _tilt := Vector2.ZERO
var _busy := false
var _rack: Interactable
var _gathered := 0.0


func _ready() -> void:
	remember()
	for bed: int in range(1, 11):
		ids.append(Hospital.in_bed(bed))
	_make_rack()
	_make_plate()
	_make_bottles()
	_make_list()
	_station = station("Type the night's blood samples", "", Vector3(0.8, 0.12, 0.3), Vector3(0.05, 0.07, 0.1), Vector3(0.05, 0.56, 0.42), Vector3(0.05, 0.02, -0.01))
	_station.field_of_view = 46.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	_rack = handle("Take a sample", Vector3(0.62, 0.16, 0.08), RACK + Vector3(0, 0.11, 0), _take_or_return)
	set_process(false)
	_show_all()


func capture() -> Dictionary:
	return {"done": done, "chosen": chosen, "counted": counted}


func restore(state: Dictionary) -> void:
	done = (state.get("done", {}) as Dictionary).duplicate()
	chosen = clampi(int(state.get("chosen", 0)), 0, ids.size() - 1)
	counted = int(state.get("counted", 39))
	clean()


## Which patient's tube is raised, or on the plate.
func who() -> String:
	return ids[chosen]


func choose(which: int) -> void:
	chosen = posmod(which, ids.size())
	sound("clink", RACK, -26.0, 1.7 + chosen * 0.04)
	_show_all()


## Wipes the plate and puts the tube back.
func clean() -> void:
	step = Step.CHOOSE
	serum = [false, false]
	has_blood = false
	rocked = 0.0
	_gathered = 0.0
	_tilt = Vector2.ZERO
	_show_all()


func begin_test() -> void:
	clean()
	step = Step.DROPS
	sound("clink", STAND, -18.0, 1.4)
	_show_all()


## A drop of serum in one hollow: 0 is anti-A, 1 is anti-B.
func add_serum(side: int) -> void:
	if step != Step.DROPS or serum[side] or _busy:
		return
	serum[side] = true
	var bottle := _bottles[side]
	await _pour(bottle, BOTTLES[side], [side], SERUM[side])
	_after_drop()


func add_blood() -> void:
	if step != Step.DROPS or has_blood or _busy:
		return
	has_blood = true
	await _pour(_tubes[chosen], STAND, [0, 1], Color("6a0c0c"))
	_after_drop()


## Rocks the plate by an amount, as holding a key does over time.
func rock(amount: float) -> void:
	if step != Step.ROCK:
		return
	rocked += amount
	if rocked >= ROCKED:
		step = Step.READ
		if who() == IVY:
			_read_ivy()
		else:
			_ask()
	_show_wells()


## True if this side goes to grains for this patient.
func clumps(side: int) -> bool:
	return String(Hospital.patient(who()).get("blood", "")).contains(TYPES[side])


func answer(which: int) -> bool:
	if step != Step.READ or who() == IVY:
		return false
	var real := String(Hospital.patient(who()).get("blood", "O"))
	if TYPES[which] != real:
		sound("wrong", Vector3.ZERO, -22.0, 1.3)
		Captions.say(self, "Look again. Grains on the left mean A. Grains on the right mean B. No grains is O.", 5.0)
		_ask()
		return false
	Captions.offer(self, [])
	_write(real)
	var hospital := Hospital.of(self)
	if who() == VISITOR and hospital != null:
		hospital.record("blood", ABOUT[real])
		Captions.say(self, "Type %s. That one is yours, so it goes on your chart." % real, 5.0)
	else:
		Captions.say(self, "%s, type %s." % [String(Hospital.patient(who()).get("name", "")), real], 3.5)
	_next()
	return true


func _write(what: String) -> void:
	var was := done.size()
	done[who()] = what
	sound("hotel_pen", Vector3(0.42, 0.02, 0), -12.0)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.tell(&"tested", {"patient": who(), "blood": what})
		if done.size() == ids.size() and was < ids.size():
			hospital.remark("Typed the whole night's rack. Not one spilled.")
			hospital.page("hospital_lab/rack_done")
	_show_list()


## The next name without a letter, once this plate has been seen.
func _next() -> void:
	var from := chosen
	await get_tree().create_timer(1.6, false).timeout
	if step != Step.READ or chosen != from:
		return
	clean()
	for i: int in ids.size():
		if not done.has(ids[posmod(from + 1 + i, ids.size())]):
			choose(from + 1 + i)
			break
	_say_hint()


func _read_ivy() -> void:
	_write(str(counted))
	Captions.say(self, "It is not clumping. It is counting.", 5.0)
	sound("hospital_lab_hush", Vector3.ZERO, -10.0)
	counted = counted + 1 if counted < 81 else 1
	_say_hint()


func _begin() -> void:
	set_process(true)
	var held := HospitalThings.carried(self, "hospital_sample")
	if not held.is_empty() and ids.has(held):
		Hands.of(_station.player).discard()
		chosen = ids.find(held)
		begin_test()
	elif step == Step.CHOOSE and done.has(who()):
		for i: int in ids.size():
			if not done.has(ids[i]):
				chosen = i
				break
	_show_all()
	if step == Step.READ:
		clean()
	_say_hint()


func _end() -> void:
	Captions.offer(self, [])
	_tilt = Vector2.ZERO
	_plate.rotation = Vector3.ZERO
	set_process(false)


func _take_or_return(player: Player) -> void:
	var held := HospitalThings.carried(self, "hospital_sample")
	var hands := Hands.of(player)
	if not held.is_empty() and ids.has(held):
		hands.discard()
		chosen = ids.find(held)
		sound("clink", RACK, -14.0, 1.5)
	elif hands.item != null:
		Captions.say(self, "One thing at a time. Miss Vale is firm about that.")
		return
	else:
		hands.take(HospitalThings.make("hospital_sample:" + who()))
		chosen = posmod(chosen + 1, ids.size())
		sound("clink", RACK, -14.0, 1.8)
	clean()


func _on_pressed(event: InputEvent) -> void:
	if step == Step.READ:
		if who() == IVY:
			if event.is_action_pressed(&"fire"):
				_next()
			return
		var pick := Captions.picked(event)
		if pick >= 0 and pick < 4:
			answer(pick)
		return
	if step == Step.CHOOSE:
		if event.is_action_pressed(&"left"):
			choose(chosen - 1)
		elif event.is_action_pressed(&"right"):
			choose(chosen + 1)
		elif event.is_action_pressed(&"fire"):
			begin_test()
		_say_hint()
	elif step == Step.DROPS:
		if event.is_action_pressed(&"left"):
			add_serum(0)
		elif event.is_action_pressed(&"right"):
			add_serum(1)
		elif event.is_action_pressed(&"fire"):
			add_blood()


func _ask() -> void:
	Captions.offer(self, ["A", "B", "AB", "O"])
	_station.say_hint("Grains on the left: A      Grains on the right: B      Both: AB      Neither: O")


func _say_hint() -> void:
	match step:
		Step.CHOOSE:
			_station.say_hint("[A] [D]  Choose a sample      [Space]  Put it to the test      [Esc]  Step back")
		Step.DROPS:
			_station.say_hint("[A]  Anti-A, left      [D]  Anti-B, right      [Space]  A drop of the sample in each")
		Step.ROCK:
			_station.say_hint("[W] [A] [S] [D]  Rock the plate gently, round and round")
		Step.READ:
			_station.say_hint("[Space]  Wipe the plate" if who() == IVY else "")


func _after_drop() -> void:
	if serum[0] and serum[1] and has_blood and step == Step.DROPS:
		step = Step.ROCK
		_say_hint()


## Something lifts over the hollows, lets a drop fall in each, and goes home.
func _pour(thing: Node3D, home: Vector3, sides: Array, color: Color) -> void:
	_busy = true
	var paint := _drop.material_override as StandardMaterial3D
	paint.albedo_color = color
	for side: int in sides:
		var over := WELLS[side] + Vector3(0.0, 0.1, 0.0)
		var way := -1.0 if thing.position.x > WELLS[side].x else 1.0
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(thing, "position", over + Vector3(-way * 0.075, 0.03, 0), 0.22)
		tween.parallel().tween_property(thing, "rotation:z", -way * 1.75, 0.24)
		await tween.finished
		_drop.position = over + Vector3(0, -0.015, 0)
		_drop.show()
		var fall := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(_drop, "position:y", WELLS[side].y, 0.13)
		await fall.finished
		_drop.hide()
		sound("hospital_lab_drop", WELLS[side], -10.0, randf_range(0.92, 1.1))
		var land := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if sides.size() == 2:
			land.tween_method(func(part: float) -> void: _looks[side].set_shader_parameter(&"blood", part), 0.0, 1.0, 0.25)
		else:
			land.tween_method(func(part: float) -> void: _looks[side].set_shader_parameter(&"wet", part), 0.0, 1.0, 0.25)
		await get_tree().create_timer(0.12, false).timeout
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(thing, "position", home, 0.22)
	back.parallel().tween_property(thing, "rotation:z", 0.0, 0.2)
	await back.finished
	_busy = false
	_show_wells()


func _process(delta: float) -> void:
	var stick := _station.stick() if step >= Step.ROCK else Vector2.ZERO
	var was := _tilt
	_tilt = _tilt.lerp(stick, 1.0 - exp(-7.0 * delta))
	_plate.rotation = Vector3(_tilt.y * 0.2, 0, -_tilt.x * 0.2)
	if step == Step.ROCK:
		rock(was.distance_to(_tilt) + _tilt.length() * delta * 0.25)
	if step == Step.READ and who() == IVY:
		_gathered = move_toward(_gathered, 1.0, delta * 0.45)
		for look: ShaderMaterial in _looks:
			look.set_shader_parameter(&"gathered", smoothstep(0.0, 1.0, _gathered))
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter(&"slosh", _tilt)


func _show_all() -> void:
	for i: int in _tubes.size():
		var out := i == chosen and step != Step.CHOOSE
		var home := RACK + Vector3((i - 4.5) * GAP, 0.022, 0)
		_tubes[i].position = STAND if out else home + (Vector3(0, 0.024, 0) if i == chosen and _station != null and _station.in_use() else Vector3.ZERO)
		_tubes[i].rotation = Vector3.ZERO
	var person := Hospital.patient(who())
	_label.text = "%s\n%s" % [String(person.get("name", "")), "bed %d" % int(person.get("bed", 0)) if who() != VISITOR else "bed 7, taken " + _today()]
	if _rack != null:
		_rack.prompt = "Take the sample: " + String(person.get("name", ""))
	_show_wells()
	_show_list()


func _show_wells() -> void:
	var part := clampf(rocked / ROCKED, 0.0, 1.0)
	for side: int in 2:
		var look := _looks[side]
		look.set_shader_parameter(&"wet", 1.0 if serum[side] else 0.0)
		look.set_shader_parameter(&"blood", 1.0 if has_blood else 0.0)
		look.set_shader_parameter(&"stirred", smoothstep(0.0, 0.6, part))
		look.set_shader_parameter(&"turned", rocked)
		look.set_shader_parameter(&"clump", smoothstep(0.35, 1.0, part) if clumps(side) else 0.0)
		look.set_shader_parameter(&"seed", 1.0 + chosen * 0.37 + side * 0.21)
		look.set_shader_parameter(&"number", (counted / 10 if side == 0 else counted % 10) if who() == IVY and step != Step.READ else (-1 if who() != IVY else (int(done.get(IVY, counted)) / 10 if side == 0 else int(done.get(IVY, counted)) % 10)))
		look.set_shader_parameter(&"gathered", _gathered)


func _show_list() -> void:
	var lines := PackedStringArray()
	for id: String in ids:
		lines.append(String(done.get(id, "")))
	_results.text = "\n".join(lines)


func _today() -> String:
	var now := Time.get_date_dict_from_system()
	return "%s %d" % [["Jan.", "Feb.", "March", "April", "May", "June", "July", "Aug.", "Sept.", "Oct.", "Nov.", "Dec."][int(now.month) - 1], int(now.day)]


func _make_rack() -> void:
	var parts: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.6, 0.016, 0.075), 0.005, "hospital_birch"), RACK + Vector3(0, 0.008, 0)],
		[Blocks.rounded_mesh(Vector3(0.6, 0.009, 0.06), 0.003, "hospital_birch"), RACK + Vector3(0, 0.074, 0)],
	]
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.rounded_mesh(Vector3(0.012, 0.085, 0.07), 0.004, "hospital_birch"), RACK + Vector3(side * 0.294, 0.045, 0)])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	for i: int in ids.size():
		var ring := cylinder(0.0115, 0.0012, RACK + Vector3((i - 4.5) * GAP, 0.0792, 0), "#3a2a1c r0.8")
		(ring.mesh as CylinderMesh).radial_segments = 14
		var tube := pivot(Vector3.ZERO)
		_tubes.append(tube)
		var own := ids[i] == VISITOR
		var ivy := ids[i] == IVY
		var pieces: Array[Array] = [
			[HospitalLab.glass(HospitalLab.TEST_TUBE, 1.0, "glass", 12), Vector3.ZERO],
			[Blocks.cylinder_mesh(Vector3(0.0135, 0.046, 0.0135), "#4a0a0a r0.25" if not ivy else "#3a0a1c r0.2"), Vector3(0, 0.026, 0)],
			[Blocks.cylinder_mesh(Vector3(0.0182, 0.012, 0.0182), HospitalLab.CORK if not own else HospitalLab.COBALT), Vector3(0, 0.104, 0)],
			[Blocks.box_mesh(Vector3(0.0125, 0.022, 0.0014), HospitalLab.PAPER if not own else "#f4e6a0 r0.9"), Vector3(0, 0.0655, 0.0078)],
		]
		for piece: Array in pieces.slice(1, 3):
			(piece[0] as CylinderMesh).radial_segments = 14
		part(HospitalLab.joined(pieces), Vector3.ZERO, tube)
		words(str(i + 1), 0.013, Vector3(0, 0.0655, 0.0088), HospitalLab.INK, "typed", tube)
	# A small stand for the tube in use.
	lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.022, 0.012), Vector2(0.0115, 0.016), Vector2(0.0115, 0.026), Vector2(0.0092, 0.026), Vector2(0.0092, 0.004)], STAND + Vector3(0, -0.001, 0), HospitalLab.BRASS)
	box(Vector3(0.15, 0.001, 0.034), Vector3(-0.115, 0.001, 0.235), HospitalLab.PAPER)
	_label = words("", 0.0105, Vector3(-0.115, 0.0022, 0.235), HospitalLab.INK, "typed")
	_label.rotation.x = -PI / 2.0


func _make_plate() -> void:
	# A rocker on two brass legs, and a white porcelain plate with two hollows.
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.014, 0.006), Vector2(0.005, 0.01), Vector2(0.004, 0.044), Vector2(0, 0.046)], Vector3(side * 0.162, 0, 0.07), HospitalLab.BRASS)
	_plate = pivot(Vector3(0, 0.046, 0.07))
	rounded(Vector3(0.3, 0.012, 0.15), 0.005, Vector3(0, 0.0045, 0), "#f4f1e8 r0.12", _plate)
	for side: int in 2:
		var at := WELLS[side] - _plate.position
		lathe([Vector2(0.0615, -0.0005), Vector2(0.059, 0.0012), Vector2(0.0565, 0.0012), Vector2(0.054, -0.0005)], at + Vector3(0, -0.0012, 0), "#dcd8cc r0.15", _plate)
		var look := HospitalLab.shader("wells")
		look.set_shader_parameter(&"serum", SERUM[side])
		_looks.append(look)
		HospitalLab.flat(Vector2.ONE * 0.132, look, _plate, at + Vector3(0, 0.0004, 0))
		var letter := words(TYPES[side], 0.017, at + Vector3(0, 0.0003, -0.0655), Color("17307f"), "sign", _plate)
		letter.rotation.x = -PI / 2.0
	_drop = ball(0.0045, Vector3.ZERO, "#6a0c0c r0.1")
	_drop.material_override = StandardMaterial3D.new()
	(_drop.material_override as StandardMaterial3D).roughness = 0.08
	_drop.hide()


func _make_bottles() -> void:
	for side: int in 2:
		var bottle := pivot(BOTTLES[side])
		_bottles.append(bottle)
		var tint := "#2f4fb8 r0.08 a0.8" if side == 0 else "#d8a028 r0.08 a0.8"
		part(HospitalLab.joined([
			[HospitalLab.glass(HospitalLab.BOTTLE, 0.72, tint), Vector3.ZERO],
			[Blocks.box_mesh(Vector3(0.034, 0.026, 0.0012), HospitalLab.PAPER), Vector3(0, 0.034, 0.0214)],
			[HospitalLab.glass([Vector2(0, 0), Vector2(0.0115, 0), Vector2(0.0125, 0.012), Vector2(0.009, 0.026), Vector2(0.0035, 0.034), Vector2(0, 0.034)] as Array[Vector2], 1.0, HospitalLab.RUBBER, 12), Vector3(0, 0.088, 0)],
		]), Vector3.ZERO, bottle)
		words("ANTI-" + TYPES[side], 0.0085, Vector3(0, 0.0475, 0.0223), Color("1c2a5c"), "sign", bottle)


func _make_list() -> void:
	var board := pivot(Vector3(0.43, 0.004, 0.02))
	board.rotation.y = -0.12
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.2, 0.006, 0.28), 0.002, "hospital_birch"), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.184, 0.001, 0.25), HospitalLab.PAPER), Vector3(0, 0.0036, 0.008)],
		[Blocks.rounded_mesh(Vector3(0.07, 0.008, 0.022), 0.003, HospitalLab.STEEL), Vector3(0, 0.007, -0.122)],
		[Blocks.cylinder_mesh(Vector3(0.007, 0.15, 0.007), HospitalLab.COBALT), HospitalLab.turned(Vector3(0.112, 0.004, 0.03), Vector3(90, 0, 4))],
	]), Vector3.ZERO, board)
	var names := PackedStringArray()
	for id: String in ids:
		names.append(String(Hospital.patient(id).get("name", "")).replace("Bartholomew ", "").replace("Desmond ", "").replace("Henrietta ", "").replace("Casimir ", "").replace("Lenore ", "").replace("August ", "").replace("Thaddeus ", "").replace("Opal ", ""))
	var title := words("TONIGHT'S BLOOD", 0.0115, Vector3(0, 0.0045, -0.094), Color("17307f"), "sign", board)
	title.rotation.x = -PI / 2.0
	var list := words("\n".join(names), 0.0125, Vector3(-0.082, 0.0045, 0.02), HospitalLab.INK, "typed", board)
	_results = words("", 0.0125, Vector3(0.05, 0.0045, 0.02), HospitalLab.BLUE_INK, "typed", board)
	for column: Label3D in [list, _results]:
		column.rotation.x = -PI / 2.0
		column.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		column.line_spacing = 14.0
	list.offset = Vector2.ZERO
