extends Prop
## The fossil preparation bench. Pick a block, clear the rock from it with three
## tools, and it goes back on display with its card.

const BLOCKS: Array[Dictionary] = [
	{"id": "trilobite", "rock": "#8b8272", "tag": "W.1934.021\nMorocco", "name": "Psychopyge elegans", "card": "Trilobite\nMorocco",
		"said": "A trilobite, Psychopyge. It crawled over a Devonian sea floor about 400 million years ago."},
	{"id": "ammonite", "rock": "#756a5e", "tag": "W.1987.140\nMontana", "name": "Exiteloceras jenneyi", "card": "Ammonite\nMontana",
		"said": "Exiteloceras, an ammonite whose coils never touch. Montana was under a warm sea then."},
	{"id": "crinoid", "rock": "#77777a", "tag": "W.1911.009\nNo place given", "name": "Decadocrinus coreyi", "card": "Crinoids\n(sea lilies)",
		"said": "Two sea lilies. They look like plants, but they are animals, related to starfish."},
	{"id": "bird", "rock": "#a39768", "tag": "PRACTICE CAST\nBavaria", "name": "Archaeopteryx siemensii", "card": "Early bird\n(cast)",
		"said": "Archaeopteryx, in plaster. It had feathers, and also teeth, claws and a long bony tail."},
	{"id": "button", "rock": "#6d655b", "tag": "FOUNDATIONS\nThis building", "name": "Not yet identified", "card": "Foundations\n455 ft down",
		"said": "A round shape like an elevator button, made of the same stone as the block."},
]
const SLOT_X := -1.42
const SLOT_STEP := 0.4
const WORK := Vector3(0.78, 1.03, 0.09)
const TILT := 28.0
const TOOL_PLACES: Array[Vector3] = [Vector3(1.12, 0.875, 0.16), Vector3(1.24, 0.875, 0.16), Vector3(1.4, 0.875, 0.16)]
const TOOL_NAMES: Array[String] = ["Pick", "Brush", "Air"]

var bench := -1 ## Which block is being worked on.
var done: Dictionary = {}

var _reliefs: Array[MuseumRelief] = []
var _slots: Array[Node3D] = []
var _cards: Array[Label3D] = []
var _handles: Array[Interactable] = []
var _touched: Dictionary = {}
var _station: PropStation
var _work: Node3D
var _tools: Array[Node3D] = []
var _tool := MuseumRelief.Tool.PICK
var _pressing := false
var _at := Vector2(0.5, 0.5)
var _mouse := Vector2.ZERO
var _meter: Label3D
var _chips: CPUParticles3D
var _dust: CPUParticles3D
var _sounds: Array[AudioStreamPlayer3D] = []
var _next_count := 0.0
var _next_word := 0.0
var _busy := false


func _ready() -> void:
	remember()
	for i: int in BLOCKS.size():
		var block := BLOCKS[i]
		var slot := pivot(Vector3(SLOT_X + SLOT_STEP * i, 1.0, -0.12))
		slot.rotation_degrees.x = 48.0
		var relief := MuseumRelief.new(block.id, Color(String(block.rock)))
		slot.add_child(relief)
		_slots.append(slot)
		_reliefs.append(relief)
		box(Vector3(0.24, 0.1, 0.004), Vector3(slot.position.x, 0.925, 0.115), "#efe8d6 r0.8")
		_cards.append(words("", 0.021, Vector3(slot.position.x, 0.925, 0.119), Color("2a2622"), "typed"))
		var index := i
		_handles.append(handle("", Vector3(0.37, 0.34, 0.24), Vector3(slot.position.x, 1.02, -0.06),
				func(_player: Player) -> void: choose(index)))
		await FloorManager.breathe(self)
	_work = pivot(WORK)
	_work.rotation_degrees.x = TILT
	_make_station()
	await FloorManager.breathe(self)
	_make_tools()
	await FloorManager.breathe(self)
	_make_particles()
	await FloorManager.breathe(self)
	_meter = words("", 0.022, Vector3(WORK.x, 0.905, 0.333), Color("e6dcc0"), "typed")
	_meter.rotation_degrees.x = -50.0
	_place(0, true)
	_count()
	_label()
	set_process(false)


func capture() -> Dictionary:
	var kept := {}
	for id: String in _touched:
		kept[id] = _find(id).capture()
	return {"bench": bench, "done": done.keys(), "work": kept}


func restore(state: Dictionary) -> void:
	for id: String in state.get("done", []):
		done[id] = true
	var kept: Dictionary = state.get("work", {})
	for id: String in kept:
		if _find(id) != null:
			_find(id).restore(kept[id])
			_touched[id] = true
	_place(clampi(int(state.get("bench", 0)), 0, BLOCKS.size() - 1), true)
	_count()
	_label()


## Puts a block on the sandbag, and the one there back in its place.
func choose(index: int) -> void:
	if _busy or index == bench:
		return
	_place(index, false)
	_count()
	_label()
	if done.has(BLOCKS[index].id):
		Captions.say(self, BLOCKS[index].said)


## Works a spot on the block, from 0 to 1 across it. Tests use this too.
func work(tool_used: int, at: Vector2, seconds: float) -> Dictionary:
	_touched[BLOCKS[bench].id] = true
	return _reliefs[bench].work(tool_used as MuseumRelief.Tool, at, seconds)


func progress() -> float:
	return _reliefs[bench].progress()


## Ends the work on this block: the last crumbs fall away and the card is written.
func finish() -> void:
	var block := BLOCKS[bench]
	if done.has(block.id) or _busy:
		return
	_busy = true
	done[block.id] = true
	_touched[block.id] = true
	_pressing = false
	_hush()
	sound("museum_lab_done", WORK, -8.0)
	var relief := _reliefs[bench]
	var tween := create_tween()
	tween.tween_method(relief.clear, 0.0, 1.0, 1.6)
	await tween.finished
	_busy = false
	_meter.text = "Clean"
	var words_said: String = block.said
	if relief.scratched > 6.0:
		words_said += " It has some new scratches."
	Captions.say(self, words_said, 7.0)
	fact("museum/prepared_" + String(block.id))
	_label()


func choose_tool(index: int) -> void:
	_tool = index as MuseumRelief.Tool
	sound("click", TOOL_PLACES[index], -18.0, 1.4)
	_hush()
	for i: int in _tools.size():
		if i != index:
			_rest(i)
	_show_tool()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_aim()
	var working := _pressing and not _busy and not done.has(BLOCKS[bench].id) and _on_block()
	if not working:
		_hush()
		return
	var result := work(_tool, _at, minf(delta, 0.05))
	if not _sounds[_tool].playing:
		_sounds[_tool].play()
	_chips.emitting = _tool == MuseumRelief.Tool.PICK and int(result.rock) > 0
	_dust.emitting = _tool != MuseumRelief.Tool.PICK or int(result.rock) > 0
	_chips.position = _spot(0.03)
	_dust.position = _chips.position
	var now := Time.get_ticks_msec() / 1000.0
	if now > _next_word:
		if result.touched:
			sound("museum_lab_scrape", WORK, -14.0, randf_range(0.9, 1.1))
			Captions.say(self, "That is bare fossil. The pick scratches it.")
			_next_word = now + 4.0
		elif _tool == MuseumRelief.Tool.PICK and int(result.chips) > 235:
			Captions.say(self, "Loose chips are in the way. Try the air.")
			_next_word = now + 9.0
	if now > _next_count:
		_next_count = now + 0.4
		_count()
		if progress() >= MuseumRelief.GOAL:
			finish()


func _make_station() -> void:
	_station = station("Work on the block", "[1] Pick   [2] Brush   [3] Air   Hold the mouse button to work", Vector3(0.44, 0.24, 0.34),
			WORK, WORK + Vector3(0.13, 0.47, 0.42), WORK + Vector3(0.13, -0.03, 0.02))
	_station.wants_mouse = true
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		set_process(true)
		_show_tool()
		if _touched.is_empty():
			Captions.say(self, "Pick away the rock, blow off the chips, brush off the dust.", 5.0))
	_station.finished.connect(func() -> void:
		_pressing = false
		_hush()
		for i: int in _tools.size():
			_rest(i)
		set_process(false))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_pressing = button.pressed
			if button.pressed:
				_aim()
				for i: int in _tools.size():
					var there := get_viewport().get_camera_3d().unproject_position(to_global(TOOL_PLACES[i] - Vector3(0, 0, 0.08)))
					if there.distance_to(_mouse) < 60.0 and not _on_block():
						choose_tool(i)
						_pressing = false
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			choose_tool(posmod(_tool - 1, 3))
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			choose_tool((_tool + 1) % 3)
	var choice := Captions.picked(event)
	if choice >= 0 and choice < 3:
		choose_tool(choice)


## Finds the spot on the block under the mouse.
func _aim() -> void:
	var camera := get_viewport().get_camera_3d()
	var from := _work.to_local(camera.project_ray_origin(_mouse))
	var way := _work.global_basis.inverse() * camera.project_ray_normal(_mouse)
	if absf(way.y) < 0.001:
		return
	var hit := from + way * ((MuseumRelief.DEPTH * 0.7 - from.y) / way.y)
	_at = Vector2(hit.x, hit.z) / MuseumRelief.SIZE + Vector2(0.5, 0.5)
	_show_tool()


func _on_block() -> bool:
	return Rect2(0, 0, 1, 1).has_point(_at)


func _spot(above: float) -> Vector3:
	var flat := (_at - Vector2(0.5, 0.5)) * MuseumRelief.SIZE
	return _work.transform * Vector3(flat.x, above, flat.y)


func _show_tool() -> void:
	if not _station.in_use():
		return
	var tip := _tools[_tool]
	if not _on_block():
		_rest(_tool)
		return
	var jitter := Vector3.ZERO
	if _pressing:
		var time := Time.get_ticks_msec() / 1000.0
		match _tool:
			MuseumRelief.Tool.PICK:
				jitter = Vector3(0, absf(sin(time * 34.0)) * 0.006, 0)
			MuseumRelief.Tool.BRUSH:
				jitter = Vector3(sin(time * 16.0) * 0.014, 0, 0)
			MuseumRelief.Tool.AIR:
				jitter = Vector3(0, sin(time * 40.0) * 0.001, 0)
	tip.position = _spot(MuseumRelief.DEPTH + (0.03 if _tool == MuseumRelief.Tool.AIR else 0.0)) + jitter
	tip.rotation_degrees = Vector3(48, 24, 0)


func _rest(index: int) -> void:
	_tools[index].position = TOOL_PLACES[index]
	_tools[index].rotation_degrees = Vector3(0, 180, 0)


func _hush() -> void:
	for made: AudioStreamPlayer3D in _sounds:
		made.stop()
	_chips.emitting = false
	_dust.emitting = false


func _count() -> void:
	_meter.text = "Clean" if done.has(BLOCKS[bench].id) else "%d%% clear" % mini(99, int(progress() / MuseumRelief.GOAL * 100.0))


func _place(index: int, instant: bool) -> void:
	if bench >= 0:
		_move(_reliefs[bench], _slots[bench], instant)
	bench = index
	_move(_reliefs[index], _work, instant)
	if not instant:
		sound("museum_lab_stone", WORK, -10.0)


func _move(relief: MuseumRelief, to: Node3D, instant: bool) -> void:
	relief.reparent(to, not instant)
	if instant:
		relief.transform = Transform3D.IDENTITY
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(relief, "transform", Transform3D.IDENTITY, 0.5)
	tween.tween_callback(func() -> void: _busy = false)


func _label() -> void:
	for i: int in BLOCKS.size():
		var block := BLOCKS[i]
		var finished: bool = done.has(block.id)
		_cards[i].text = block.card if finished else block.tag
		_handles[i].enabled = i != bench
		_handles[i].prompt = ("Look at " + String(block.name) if finished and i < 4 else "Look at the last block" if finished
				else "Put block %d on the bench" % (i + 1))


func _find(id: String) -> MuseumRelief:
	for relief: MuseumRelief in _reliefs:
		if relief.id == id:
			return relief
	return null


## Each tool points along -Z from its tip, which is the origin.
func _make_tools() -> void:
	var pick := pivot(Vector3.ZERO)
	tube([Vector3(0, 0, 0), Vector3(0, 0.003, 0.012), Vector3(0, 0.0, 0.04), Vector3(0, 0, 0.07)], 0.0016, "chrome", pick)
	tube([Vector3(0, 0, 0.065), Vector3(0, 0, 0.16)], 0.0045, "#7d8388 r0.35 m1", pick)
	for i: int in 5:
		tube([Vector3(0, 0, 0.075 + i * 0.008), Vector3(0, 0, 0.078 + i * 0.008)], 0.0053, "#54595d r0.5 m1", pick)
	var brush := pivot(Vector3.ZERO)
	for i: int in 14:
		var turn := TAU * i / 14.0
		var out := Vector3(cos(turn), sin(turn), 0)
		tube([out * 0.0085, out * 0.007 + Vector3(0, 0, 0.034)], 0.0024, ["#d9c79a r0.9", "#c4ae7c r0.9"][i % 2], brush)
	tube([Vector3(0, 0, 0.03), Vector3(0, 0, 0.052)], 0.0095, "museum_brass", brush)
	tube([Vector3(0, 0, 0.05), Vector3(0, 0, 0.11), Vector3(0, 0, 0.17)], 0.0065, "#8c2f22 r0.35", brush)
	var air := pivot(Vector3.ZERO)
	tube([Vector3.ZERO, Vector3(0, 0, 0.05)], 0.0035, "#1c1c1c r0.4", air)
	part(Shapes.sphere(Vector3(0.05, 0.05, 0.085), Blocks.material("#9c3a2c r0.55")), Vector3(0, 0, 0.085), air)
	_tools.assign([pick, brush, air])
	for i: int in 3:
		_rest(i)
		var label := words("%d  %s" % [i + 1, TOOL_NAMES[i]], 0.017, TOOL_PLACES[i] + Vector3(0, 0.0, 0.06), Color("e6dcc0"), "typed")
		label.rotation_degrees.x = -80.0
	for id: String in ["loop_museum_lab_pick", "loop_museum_lab_brush", "loop_museum_lab_air"]:
		_sounds.append(loop(id, WORK, -10.0, 9.0))


func _make_particles() -> void:
	_chips = _particles("#6f675a r0.9", 0.0035, 26, 0.5)
	_chips.gravity = Vector3(0, -2.6, 0)
	_chips.initial_velocity_min = 0.25
	_chips.initial_velocity_max = 0.6
	_dust = _particles("#cfc4ae r1 a0.16", 0.016, 30, 0.9)
	_dust.gravity = Vector3(0, 0.05, 0)
	_dust.initial_velocity_min = 0.08
	_dust.initial_velocity_max = 0.22
	_dust.scale_amount_max = 2.2


func _particles(material: String, size: float, count: int, seconds: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.emitting = false
	made.amount = count
	made.lifetime = seconds
	made.local_coords = false
	made.mesh = Shapes.sphere(Vector3.ONE * size, Blocks.material(material), 8)
	made.direction = Vector3(0, 0.8, -0.5)
	made.spread = 55.0
	made.scale_amount_min = 0.5
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	made.emission_sphere_radius = 0.012
	add_child(made)
	return made
