class_name RomeHeavensDesk
extends Prop
## The storm desk. Five ropes come down to it from the machines, and a cue roll runs across
## it. The ropes always work. The roll plays the storm of act one, scene three, while Casca
## and Cassius go through it underneath, and the prompter has a view.

const PROGRAM := "res://data/julius_caesar/heavens_storm.json"
const ROPES: Array[StringName] = [&"wind", &"rain", &"run", &"sheet", &"lightning"]
const NEAR := 0.75 # Seconds either side that count at all.
const EXACT := 0.3

var going := false
var time := 0.0
## How many cues of the best performance were near and on the word, or -1 before the first.
var best := -1
var played := 0
var marks := PackedInt32Array()

var _program: Dictionary = {}
var _station: PropStation
var _roll: RomeHeavensRoll
var _sheet: SubViewport
var _handles: Array[Node3D] = []
var _rollers: Array[Node3D] = []
var _voice: Voice # Up from the trap.
var _prompter: Voice
var _storm_before := 0.7
var _before: Dictionary[StringName, bool] = {}
var _drop := PackedFloat32Array([0, 0, 0, 0, 0])
var _left_early := false


func _ready() -> void:
	_program = Building.read_json(PROGRAM)
	_build_roll()
	for i: int in 5:
		var node := pivot(Vector3(-0.44 + 0.22 * i, 1.5, -0.5))
		cylinder(0.011, 3.6, Vector3(0, 1.8, 0), "#a58d62 r0.95", node)
		var grip := part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.1), Vector2(0.026, -0.09), Vector2(0.03, -0.02), Vector2(0.02, 0.05), Vector2(0.028, 0.08), Vector2(0, 0.1)]), Blocks.material(["#8d9aa8 r0.6", "#4d6f8a r0.6", "#3b3b3d r0.5", "#a8623a r0.5", "#d9a53c r0.5"][i])), Vector3.ZERO, node)
		grip.scale = Vector3.ONE * 1.25
		words(str(i + 1), 0.05, Vector3(0, 0, 0.042), Color("f0e6cc"), "serif_bold", node)
		_handles.append(node)
	_station = station("Work the storm", "1 to 5 pull the ropes, or A, D and Space     Q begins the scene     Esc leaves", Vector3(1.3, 0.9, 0.6), Vector3(0, 1.0, 0.25), Vector3(0, 1.9, 0.82), Vector3(0, 1.22, -0.42))
	_station.field_of_view = 78.0
	_station.pressed.connect(_pressed)
	_station.finished.connect(_stop)
	_voice = Voice.add_to(self, Vector3(0, 0.1, -2.2), 2.0)
	_voice.earshot = 0.0 # The words are on the roll.
	_prompter = Voice.add_to(self, Vector3(1.4, 1.5, 0.6))
	remember()
	_write_notes()
	set_process(false)


func in_use() -> bool:
	return _station.in_use()


func points() -> int:
	var sum := 0
	for mark: int in marks:
		sum += maxi(mark, 0)
	return sum


## Starts the scene from the top.
func begin() -> void:
	going = true
	time = 0.0
	_left_early = false
	marks.clear()
	marks.resize((_program.cues as Array).size())
	var rome := Rome.of(self)
	if rome != null:
		_storm_before = rome.storm
		rome.set_storm(1.0)
		rome.set("_next_bolt", 120.0) # No lightning but ours.
	for id: StringName in [&"wind", &"rain"]:
		var made := RomeHeavens.machine(self, id)
		if made != null:
			_before[id] = bool(made.get("running"))
			if _before[id]:
				made.call("work", false, false)
	sound("rome_heavens_bell", Vector3(1.0, 1.3, 0), -8.0)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)


## Pulls a rope: works its machine, and marks the cue if one was due.
func pull(lane: int) -> void:
	_drop[lane] = 1.0
	_roll.chosen = lane
	set_process(true)
	var made := RomeHeavens.machine(self, ROPES[lane])
	if made != null:
		if lane < 2:
			made.call("work", not bool(made.get("running")), not going)
		else:
			made.call("work")
	if going:
		_mark(lane)


func _mark(lane: int) -> void:
	var cues: Array = _program.cues
	var nearest := -1
	for i: int in cues.size():
		if marks[i] == 0 and StringName(cues[i][1]) == ROPES[lane] and absf(float(cues[i][0]) - time) < NEAR:
			if nearest < 0 or absf(float(cues[i][0]) - time) < absf(float(cues[nearest][0]) - time):
				nearest = i
	if nearest >= 0:
		marks[nearest] = 2 if absf(float(cues[nearest][0]) - time) <= EXACT else 1
		sound("rome_heavens_tick", Vector3(0, 1.1, 0), -10.0 if marks[nearest] == 2 else -18.0, 1.3)


func _pressed(event: InputEvent) -> void:
	var number := Captions.picked(event)
	if number >= 0 and number < 5:
		pull(number)
	elif event.is_action_pressed(&"left"):
		_choose(-1)
	elif event.is_action_pressed(&"right"):
		_choose(1)
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		pull(_roll.chosen)
	elif event.is_action_pressed(&"extra"):
		if going:
			_stop()
		else:
			begin()


func _choose(step: int) -> void:
	_roll.chosen = clampi(_roll.chosen + step, 0, 4)
	_paint()


func _process(delta: float) -> void:
	var moving := going
	for i: int in 5:
		if _drop[i] > 0.0:
			moving = true
			_drop[i] = maxf(_drop[i] - delta * 2.6, 0.0)
			_handles[i].position.y = 1.5 - 0.2 * sin(minf(_drop[i] * 1.2, 1.0) * PI)
	_roll.pulled = _drop
	if going:
		_run(delta)
	if moving:
		_paint()
	elif not _prompter.is_speaking():
		set_process(false)


func _run(delta: float) -> void:
	var before := time
	time += delta
	for line: Array in _program.said:
		if before < float(line[0]) and time >= float(line[0]):
			(_prompter if String(line[2]).is_empty() else _voice).speak("rome_heavens/" + String(line[1]))
	var cues: Array = _program.cues
	for i: int in cues.size():
		if marks[i] == 0 and time > float(cues[i][0]) + NEAR:
			marks[i] = -1
	for i: int in 2:
		_rollers[i].rotation.x += delta * 1.1
	if time >= float(_program.long):
		_finish_scene()


func _finish_scene() -> void:
	going = false
	played += 1
	var most := marks.size() * 2
	var share := float(points()) / most
	best = maxi(best, points())
	var verdict := "none"
	for one: Array in [[0.9, "perfect"], [0.7, "good"], [0.4, "fair"], [0.001, "poor"]]:
		if share >= float(one[0]):
			verdict = one[1]
			break
	_prompter.speak("rome_heavens/prompt_" + verdict)
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["heavens_best_storm"] = best
		rome.tell(&"storm_played", {"share": share})
		Rome.play(self, "1.3")
	_put_back()
	_write_notes()


## Leaves the scene in the middle, and puts the weather back as it was.
func _stop() -> void:
	if not going:
		return
	going = false
	if time > 6.0:
		_prompter.speak("rome_heavens/prompt_left")
	_voice.quiet()
	_put_back()
	_write_notes()


func _put_back() -> void:
	var rome := Rome.of(self)
	if rome != null:
		rome.set_storm(_storm_before)
	for id: StringName in _before:
		var made := RomeHeavens.machine(self, id)
		if made != null and bool(made.get("running")) != _before[id]:
			made.call("work", _before[id], false)


func _write_notes() -> void:
	_roll.notes.clear()
	if played == 0 or marks.is_empty():
		_roll.notes.append("Two gentlemen, no umbrella. Give it")
		_roll.notes.append("them on the word, not after. H.G.")
	else:
		var exact := 0
		var near := 0
		for mark: int in marks:
			exact += 1 if mark == 2 else 0
			near += 1 if mark == 1 else 0
		_roll.notes.append("%d on the word, %d near it," % [exact, near])
		_roll.notes.append("%d left to the imagination." % (marks.size() - exact - near))
	if best >= 0:
		_roll.notes.append("Best so far: %d of %d." % [best, (_program.cues as Array).size() * 2])
	_paint()


func _paint() -> void:
	_roll.time = time
	_roll.going = going
	_roll.marks = marks
	_roll.queue_redraw()
	if not going:
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _build_roll() -> void:
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(RomeHeavensRoll.SIZE)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	_roll = RomeHeavensRoll.new()
	_roll.program = _program
	_roll.lanes = ROPES
	_sheet.add_child(_roll)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _sheet.get_texture()
	paint.emission_enabled = true
	paint.emission_texture = _sheet.get_texture()
	paint.emission_energy_multiplier = 0.32
	paint.roughness = 0.9
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var page := PlaneMesh.new()
	page.size = Vector2(1.0, 0.64)
	page.material = paint
	var slope := pivot(Vector3(0, 1.075, 0.02)) # Leaning toward whoever works it.
	slope.rotation.x = deg_to_rad(34.0)
	part(page, Vector3(0, 0.012, 0), slope)
	for z: float in [-0.35, 0.35]:
		var roller := pivot(Vector3(0, 0.0, z), slope)
		var paper := cylinder(0.034, 1.02, Vector3.ZERO, "#d9c79c r0.9", roller)
		paper.rotation.z = PI / 2.0
		var rod := cylinder(0.014, 1.24, Vector3.ZERO, "#8a5a34 r0.5", roller)
		rod.rotation.z = PI / 2.0
		box(Vector3(0.014, 0.1, 0.02), Vector3(0.62, 0.04, 0), "#34322f r0.6 m0.6", roller)
		RomeHeavensKit.merge(roller)
		_rollers.append(roller)


func capture() -> Dictionary:
	return {"best": best, "played": played}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", best))
	played = int(state.get("played", played))
	_write_notes()
