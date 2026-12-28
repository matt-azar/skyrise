extends Prop
## The Lumascan microfilm reader. Carry a reel here or pick one lying beside it,
## and read forty pages of newspapers and plans off the glass.
##
## The origin is where it rests on a desk. A page is drawn only when the film
## comes near it, and three are kept.

const SCREEN := Vector2(0.45, 0.5)
const MIDDLE := Vector3(0, 0.6, -0.012)
const TILT := deg_to_rad(-6.0)
const GAP := 0.09
const BASE_HEIGHT := 1.06 # Page heights on the glass at the lowest power.
const MOST := 5.5
const LEADER := -1.5
const MARKS := "office80.film_marks"
const COPIES := 6

## Reels lying beside the machine from the start: ids in newspapers.json.
@export var beside: Array = ["1926", "1965", "1986"]
## The reel somebody left in it, or "".
@export var loaded := ""

enum { EMPTY, THREADING, READING, REWINDING }

var reel := ""
var frame := 0.0
var pan := 0.5
var zoom := 1.0
var focus := 0.0
var speed := 0.0 # Frames a second.
var negative := false
var lamp_on := false
var state := EMPTY
var pile: Array[String] = []
var copies: Array[Dictionary] = []

var _station: PropStation
var _glass: ShaderMaterial
var _slots: Array[Slot] = []
var _wide: Transform3D
var _close: Transform3D
var _lamp: OmniLight3D
var _lamp_level := 0.0
var _zoom_wanted := 1.0
var _held_for := 0.0
var _reels: Array[Node3D] = []
var _film: Node3D
var _crank: Node3D
var _lens: Node3D
var _counter: Label3D
var _power: Label3D
var _switches: Array[Node3D] = []
var _pile_at: Node3D
var _tray: Node3D
var _tray_handle: Interactable
var _reel_handle: Interactable
var _wind: AudioStreamPlayer3D
var _fan: AudioStreamPlayer3D
var _printing := false
var _choosing := false
var _since_draw := 0.0
var _threading: Tween


## A page of the film being kept as a picture.
class Slot:
	var view: SubViewport
	var page: Office80NewsPage
	var frame := -9
	var wait := 0


func _ready() -> void:
	for id: Variant in beside:
		if Office80NewsPage.reels().has(str(id)):
			pile.append(str(id))
	_make_glass()
	_make_parts()
	_wind = loop("loop_office80_film_wind", Vector3(0, 0.2, 0.1), -14.0)
	_fan = loop("loop_office80_reader_fan", Vector3(0, 0.4, -0.2), -24.0, 5.0)
	var normal := Vector3(0, sin(-TILT), cos(-TILT))
	_station = station("Use the microfilm reader", "", Vector3(0.5, 0.52, 0.12), Vector3(0, 0.6, 0.1), MIDDLE + normal * 0.53, MIDDLE)
	_station.field_of_view = 57.0
	_close = _station.view.transform
	var eye := Vector3(0, 0.72, 0.86)
	_wide = Transform3D(Basis.looking_at(Vector3(0, 0.4, 0) - eye), eye - _station.position)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	handle("Lamp switch", Vector3(0.05, 0.05, 0.05), Vector3(-0.005, 0.04, 0.34), func(_p: Player) -> void: switch_lamp(not lamp_on))
	_reel_handle = handle("Take the reel", Vector3(0.11, 0.11, 0.06), Vector3(-0.2, 0.2, 0.13), _take_reel)
	_tray_handle = handle("Take the copies", Vector3(0.24, 0.06, 0.2), Vector3(-0.15, 0.04, 0.42), _take_copy)
	_tray_handle.enabled = false
	add_to_group(&"office80_microfilm_reader")
	remember()
	if not loaded.is_empty() and Office80NewsPage.reels().has(loaded):
		_mount(loaded)
		_recall()
	_show()


func _make_glass() -> void:
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/office80/microfilm.gdshader")
	_glass.set_shader_parameter(&"screen_aspect", SCREEN.x / SCREEN.y)
	_glass.set_shader_parameter(&"gap", GAP)
	var screen := part(_curved(SCREEN, 0.012), MIDDLE)
	screen.name = "Glass"
	screen.rotation.x = TILT
	screen.material_override = _glass
	_lamp = lamp(MIDDLE + Vector3(0, -0.05, 0.22), Color("fff2dc"), 0.0, 1.5)
	_lamp.light_specular = 0.0


## Glass that bulges a little toward the reader.
static func _curved(shape: Vector2, bulge: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 10
	for y: int in STEPS + 1:
		for x: int in STEPS + 1:
			var at := Vector2(x, y) / STEPS
			var c := at * 2.0 - Vector2.ONE
			var rise := (1.0 - c.x * c.x) * (1.0 - c.y * c.y)
			tool.set_uv(at)
			tool.set_normal(Vector3(c.x * bulge * 4.0 / shape.x, -c.y * bulge * 4.0 / shape.y, 1.0).normalized())
			tool.add_vertex(Vector3(c.x * shape.x / 2, -c.y * shape.y / 2, rise * bulge))
	for y: int in STEPS:
		for x: int in STEPS:
			var a := y * (STEPS + 1) + x
			for i: int in [a, a + 1, a + STEPS + 1, a + 1, a + STEPS + 2, a + STEPS + 1]:
				tool.add_index(i)
	return tool.commit()


func _make_parts() -> void:
	for side: int in 2:
		var axle := pivot(Vector3(-0.2 if side == 0 else 0.2, 0.2, 0.1))
		_reels.append(axle)
	# The film from reel to reel, over the rollers and across the light.
	_film = pivot(Vector3(0, 0, 0.1))
	for run: Array in [[Vector2(-0.2, 0.157), Vector2(-0.11, 0.131)], [Vector2(-0.11, 0.131), Vector2(0.11, 0.131)], [Vector2(0.11, 0.131), Vector2(0.2, 0.157)]]:
		var from: Vector2 = run[0]
		var to: Vector2 = run[1]
		var strip := box(Vector3(from.distance_to(to), 0.0008, 0.034), Vector3((from.x + to.x) / 2, (from.y + to.y) / 2, 0), "#2c1f1a r0.15 a0.85", _film)
		strip.rotation.z = (to - from).angle()
	_crank = pivot(Vector3(0.2, 0.2, 0.13))
	var arm := rounded(Vector3(0.014, 0.075, 0.008), 0.003, Vector3(0, 0.026, 0.004), "chrome", _crank)
	arm.name = "Arm"
	var hub := cylinder(0.014, 0.016, Vector3(0, 0, 0.004), "#3a2c22 r0.5", _crank)
	hub.rotation.x = PI / 2
	var knob := lathe([Vector2(0, 0), Vector2(0.009, 0), Vector2(0.007, 0.008), Vector2(0.011, 0.026), Vector2(0.008, 0.033), Vector2(0, 0.034)], Vector3(0, 0.055, 0.008), "#1a1816 r0.3", _crank)
	knob.rotation.x = PI / 2
	_lens = pivot(Vector3(0, 0.205, 0.1))
	lathe([Vector2(0.026, 0), Vector2(0.034, 0.004), Vector2(0.034, 0.02), Vector2(0.03, 0.024), Vector2(0, 0.024)], Vector3.ZERO, "#b08a44 r0.35 m1", _lens)
	for i: int in 16:
		var a := TAU * i / 16
		box(Vector3(0.002, 0.014, 0.004), Vector3(sin(a) * 0.0345, 0.012, cos(a) * 0.0345), "#8a6a30 r0.4 m1", _lens).rotation.y = a
	var panel := Vector3(0, 0.036, 0.323)
	for i: int in 3:
		var x: float = [-0.005, 0.07, 0.145][i]
		var switch := pivot(panel + Vector3(x, 0, 0))
		_switches.append(switch)
		if i == 2:
			var button := cylinder(0.012, 0.012, Vector3(0, 0, 0.003), "#ff9a30 r0.35 g0.5", switch)
			button.rotation.x = PI / 2
		else:
			rounded(Vector3(0.018, 0.028, 0.012), 0.003, Vector3.ZERO, "#1a1816 r0.35", switch)
			box(Vector3(0.008, 0.002, 0.001), Vector3(0, 0.008, 0.0062), "#ece6d4 r0.7", switch)
		words(["LAMP", "POS / NEG", "COPY"][i], 0.0085, panel + Vector3(x, 0.026, 0.0008), Color("ece6d4"), "sign").visibility_range_end = 3.0
	box(Vector3(0.056, 0.022, 0.003), panel + Vector3(0.225, 0.008, 0.0), "#120f0c r0.2")
	_counter = words("0000", 0.018, panel + Vector3(0.213, 0.008, 0.002), Color("ffb000"), "terminal")
	_power = words("18X", 0.014, panel + Vector3(0.242, 0.008, 0.002), Color("ffb000"), "terminal")
	_counter.position.x = panel.x + 0.215
	words("FRAME", 0.0075, panel + Vector3(0.213, 0.025, 0.0008), Color("ece6d4"), "sign").visibility_range_end = 3.0
	var badge := words("LUMASCAN", 0.017, Vector3(0.0, 0.8935, 0.2562), Color("3a2c22"), "round")
	badge.visibility_range_end = 6.0
	_pile_at = pivot(Vector3(-0.39, 0, 0.02))
	_tray = pivot(Vector3(-0.15, 0.018, 0.33))


# Reels

## Threads a reel. At once, as when a floor is loaded, or with the ceremony.
func load_reel(id: String) -> void:
	if state != EMPTY or not Office80NewsPage.reels().has(id):
		return
	pile.erase(id)
	_mount(id)
	state = THREADING
	frame = LEADER
	focus = 0.7
	switch_lamp(true)
	sound("office80_film_thread", Vector3(0, 0.2, 0.12), -4.0)
	_station.say_hint("Threading the film")
	var mark: Array = _mark()
	_threading = create_tween()
	_threading.tween_interval(1.7)
	_threading.tween_callback(func() -> void:
		if _station.in_use():
			_look(_close))
	_threading.tween_method(func(at: float) -> void:
		speed = (at - frame) * 60.0
		frame = at, LEADER, float(mark[0]), 1.7 + 0.25 * absf(mark[0])).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_threading.parallel().tween_property(self, "focus", 0.0, 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_threading.tween_callback(func() -> void:
		state = READING
		_recall()
		_describe())
	fact("office80_reel:" + id)
	_show()


func _mount(id: String) -> void:
	reel = id
	state = READING
	for slot: Slot in _slots:
		slot.view.queue_free()
	_slots.clear()
	var pixels := Office80NewsPage.pixels(id)
	for i: int in 3:
		var slot := Slot.new()
		slot.view = SubViewport.new()
		slot.view.size = pixels
		slot.view.disable_3d = true
		slot.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		SecondView.start_dark(slot.view)
		add_child(slot.view)
		_slots.append(slot)
		_glass.set_shader_parameter(["page_a", "page_b", "page_c"][i], slot.view.get_texture())
	_glass.set_shader_parameter(&"aspect", _aspect())
	_glass.set_shader_parameter(&"frames", float(Office80NewsPage.frames(id)))
	_glass.set_shader_parameter(&"worn", 1.0 if Office80NewsPage.reels()[id].get("worn", false) else 0.0)
	_glass.set_shader_parameter(&"slots", Vector3.ONE * -9.0)
	zoom = least()
	_zoom_wanted = zoom
	pan = 0.5


## Winds the film back and puts the reel with the others.
func unload(then := "") -> void:
	if state != READING:
		return
	_keep_mark()
	state = REWINDING
	sound("office80_film_end", Vector3(0, 0.2, 0.12), -6.0)
	_station.say_hint("Rewinding")
	var tween := create_tween()
	tween.tween_method(func(at: float) -> void:
		speed = (at - frame) * 60.0
		frame = at, frame, LEADER, 0.7 + 0.12 * maxf(frame, 0.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.5)
	tween.tween_callback(func() -> void:
		pile.append(reel)
		_clear()
		if not then.is_empty():
			load_reel(then)
		elif _station.in_use():
			_choose())


func _clear() -> void:
	reel = ""
	state = EMPTY
	speed = 0.0
	for slot: Slot in _slots:
		slot.view.queue_free()
	_slots.clear()
	_show()


func _take_reel(player: Player) -> void:
	if state != READING:
		return
	_keep_mark()
	var taken := reel
	_clear()
	sound("office80_film_box", Vector3(-0.2, 0.2, 0.1), -6.0)
	Hands.of(player).take(Office80Microfilm.make(taken))


func _aspect() -> float:
	var pixels := Office80NewsPage.pixels(reel)
	return float(pixels.x) / pixels.y


## The lowest power, which shows a whole page.
func least() -> float:
	return minf(1.0, BASE_HEIGHT * SCREEN.x / SCREEN.y / (_aspect() * 1.03)) if not reel.is_empty() else 1.0


func _mark() -> Array:
	var marks: Dictionary = Facts.value(MARKS, {})
	return marks.get(reel, [0.0, 0.5, least()])


func _keep_mark() -> void:
	if state == READING:
		var marks: Dictionary = (Facts.value(MARKS, {}) as Dictionary).duplicate()
		marks[reel] = [clampf(frame, 0.0, Office80NewsPage.frames(reel) - 1.0), pan, _zoom_wanted]
		Facts.put(MARKS, marks)


func _recall() -> void:
	var mark := _mark()
	frame = mark[0]
	pan = mark[1]
	_zoom_wanted = mark[2]


# Using it

func _begin() -> void:
	var carried := Office80Microfilm.reel_of(Hands.of(_station.player).item)
	if not carried.is_empty() and state in [EMPTY, READING]:
		Hands.of(_station.player).discard()
		_look(_wide, 0.0)
		if state == READING:
			unload(carried)
		else:
			load_reel(carried)
	elif state == EMPTY:
		_choose()
	else:
		_look(_close, 0.0)
		if not lamp_on:
			switch_lamp(true)
		_describe()


func _finish() -> void:
	_keep_mark()
	_wind.stop()
	speed = 0.0
	if _choosing:
		_choosing = false
		if is_inside_tree():
			Captions.offer(self, [])


## Lists the reels lying beside the machine.
func _choose() -> void:
	_look(_wide)
	_choosing = true
	if pile.is_empty():
		Captions.say(self, "There is no reel in it. The cabinet has some.", 5.0)
		_station.say_hint("No film")
		return
	Captions.offer(self, pile.map(Office80Microfilm.title))
	_station.say_hint("Choose a reel")


func _look(at: Transform3D, seconds := 0.7) -> void:
	if seconds <= 0.0:
		_station.view.transform = at
		return
	create_tween().tween_property(_station.view, "transform", at, seconds).set_trans(Tween.TRANS_SINE)


func _describe() -> void:
	_station.say_hint("[A] [D]  Wind   [W] [S]  Move   [Wheel]  Zoom   [Q] [E]  Focus   [L]  Lamp   [N]  Negative   [P]  Copy   [R]  Reels")


func _on_pressed(event: InputEvent) -> void:
	if _choosing:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < pile.size():
			_choosing = false
			Captions.offer(self, [])
			load_reel(pile[picked])
		return
	if state != READING:
		return
	if event is InputEventMouseMotion:
		var way := (event as InputEventMouseMotion).screen_relative * 0.0011 * Settings.mouse_sensitivity * BASE_HEIGHT / zoom
		frame += way.x / _pitch()
		pan += way.y
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			magnify(1.14)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			magnify(1.0 / 1.14)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).physical_keycode:
			KEY_L: switch_lamp(not lamp_on)
			KEY_N: turn_negative()
			KEY_P, KEY_SPACE: copy_page()
			KEY_R: unload()
	elif event is InputEventJoypadButton and event.is_action_pressed(&"fire"):
		copy_page()


func magnify(by: float) -> void:
	_zoom_wanted = clampf(_zoom_wanted * by, least(), MOST)


func switch_lamp(on: bool) -> void:
	if lamp_on == on:
		return
	lamp_on = on
	sound("office80_reader_switch", Vector3(0, 0.04, 0.33), -8.0)
	if on:
		_fan.play()
	else:
		_fan.stop()
	_show_switches()


func turn_negative() -> void:
	negative = not negative
	sound("office80_reader_switch", Vector3(0.07, 0.04, 0.33), -10.0, 1.15)
	_show_switches()


## Prints the story in the middle of the glass on a sheet of office paper.
func copy_page() -> void:
	if _printing or state != READING:
		return
	if copies.size() >= COPIES:
		sound("office80_reader_switch", Vector3(0.14, 0.04, 0.33), -8.0, 0.8)
		Captions.say(self, "The copy tray is full.", 3.0)
		return
	var sheet := sheet_here()
	_printing = true
	sound("office80_film_print", Vector3(-0.15, 0.05, 0.3), -5.0)
	var press := create_tween()
	press.tween_property(_switches[2], "position:z", 0.319, 0.06)
	press.tween_property(_switches[2], "position:z", 0.323, 0.12)
	var paper := _lay_copy(sheet, copies.size())
	paper.position.z = -0.15
	var out := create_tween()
	out.tween_interval(0.9)
	out.tween_property(paper, "position:z", 0.0, 1.5)
	out.tween_callback(func() -> void:
		_printing = false
		copies.append(sheet)
		_tray_handle.enabled = true
		_tray_handle.prompt = "Take the copy" if copies.size() == 1 else "Take a copy"
		if _station.in_use():
			Captions.say(self, "Your copy is in the tray.", 3.0))
	Facts.put("office80.microfilm_copied")


## The sheet a copy would be: the story nearest the middle of the glass.
func sheet_here() -> Dictionary:
	var at := clampi(roundi(frame), 0, Office80NewsPage.frames(reel) - 1)
	var page: Office80NewsPage = null
	for slot: Slot in _slots:
		if slot.frame == at:
			page = slot.page
	var made := page == null
	if made:
		page = Office80NewsPage.new(reel, at)
	var spot := Vector2(((frame - at) * _pitch() / _aspect() + 0.5) * page.size.x, pan * page.size.y)
	var sheet := make_sheet(reel, at, page.copy_of(spot))
	if made:
		page.free()
	return sheet


static func make_sheet(id: String, at: int, blocks: Array) -> Dictionary:
	var info: Dictionary = Office80NewsPage.reels()[id]
	var pages: Array = info.pages
	var header := String(info.label)
	if at > 0 and at <= pages.size() and not (pages[at - 1] as Dictionary).has("sheet"):
		header = "The Manhattan Evening Ledger, %s, page %d" % [String(pages[at - 1].date).capitalize(), at]
	if blocks.is_empty():
		for line: String in info.card:
			if not line.strip_edges().is_empty():
				blocks = blocks + [{"text": line, "center": true, "points": 34}]
	var top := [{"small": header}, {"line": true}]
	var laid: Array = [top.duplicate()]
	var used := 60.0
	for block: Dictionary in blocks:
		var tall := _tall(block)
		if used + tall > 800.0 and used > 60.0:
			if laid.size() == 3:
				break
			laid.append(top.duplicate())
			used = 60.0
		laid[-1].append(block)
		used += tall
	return {"name": "microfilm copy", "style": "newspaper", "paper": "e4e2dc", "size": [0.21, 0.28], "pages": laid}


## About how tall a block will be on a Document page.
static func _tall(block: Dictionary) -> float:
	if block.has("columns"):
		return (block.columns as Array).size() * 40.0
	var points := int(block.get("points", 26))
	var face := "serif_bold" if block.has("title") else "serif"
	var line := String(block.get("title", block.get("text", block.get("small", ""))))
	return Lettering.font(face).get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, 660, points).y * 1.08 + 22.0


func _lay_copy(sheet: Dictionary, number: int) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = OfficePaper.size_of(sheet)
	mesh.material = Office80Sheets.page_material(self, sheet)
	var paper := part(mesh, Vector3.ZERO, _tray)
	paper.rotation = Vector3(-PI / 2, 0, 0)
	paper.position = Vector3(0.004 * (number % 3 - 1), 0.002 * number, 0)
	return paper


func _take_copy(player: Player) -> void:
	if copies.is_empty() or _printing:
		return
	var sheet: Dictionary = copies.pop_back()
	_show_copies()
	sound("page", Vector3(-0.15, 0.05, 0.4), -8.0)
	Hands.of(player).take(Office80Sheets.hold(sheet))


# Every frame

func _pitch() -> float:
	return _aspect() + GAP


func _process(delta: float) -> void:
	var goal := 1.0 if lamp_on else 0.0
	var moving := _station.in_use() or state in [THREADING, REWINDING]
	if not moving and is_equal_approx(_lamp_level, goal) and _all_drawn():
		return
	_lamp_level = move_toward(_lamp_level, goal, delta * (2.2 if lamp_on else 6.0))
	if state == READING and _station.in_use():
		_steer(delta)
	_draw_pages(delta)
	_show_film(delta)


func _steer(delta: float) -> void:
	var stick := _station.stick()
	var turn := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	focus = clampf(focus + turn * delta * 0.7, -1.0, 1.0)
	magnify(1.0 + delta * 1.2 * (float(Input.is_physical_key_pressed(KEY_EQUAL)) - float(Input.is_physical_key_pressed(KEY_MINUS))))
	zoom = lerpf(zoom, _zoom_wanted, 1.0 - exp(-9.0 * delta))
	# A touch creeps along a column. Holding on runs the motor up.
	_held_for = _held_for + delta if absf(stick.x) > 0.3 else 0.0
	var fast := Input.is_action_pressed(&"sprint")
	var crawl := 0.55 * BASE_HEIGHT * SCREEN.x / SCREEN.y / zoom / _pitch()
	var top := 6.5 if fast else lerpf(crawl, 2.4, smoothstep(0.7, 2.2, _held_for))
	var rate := 5.0 if stick.x != 0.0 else 7.0
	speed = lerpf(speed, stick.x * top, 1.0 - exp(-rate * delta))
	frame += speed * delta
	var last := Office80NewsPage.frames(reel) - 1.0
	if frame < -0.3 or frame > last + 0.3:
		if absf(speed) > 1.5:
			sound("office80_film_end", Vector3(0, 0.2, 0.12), -12.0, 1.2)
		frame = clampf(frame, -0.3, last + 0.3)
		speed = 0.0
	if stick.x == 0.0 and absf(speed) < 0.25 and zoom < least() * 1.12:
		frame = lerpf(frame, roundf(frame), 1.0 - exp(-5.0 * delta)) # The detent at each frame.
	pan += stick.y * delta * 0.6 * BASE_HEIGHT / zoom
	var half := BASE_HEIGHT / zoom / 2.0
	pan = 0.5 if half >= 0.5 else clampf(pan, half - 0.03, 1.03 - half)


func _all_drawn() -> bool:
	if state == EMPTY or not lamp_on:
		return true
	for slot: Slot in _slots:
		if slot.wait > 0:
			return false
	return _missing() < 0


## The nearest frame that should have a picture and has none, or -1.
func _missing() -> int:
	var here := clampi(roundi(frame), 0, Office80NewsPage.frames(reel) - 1)
	var ahead := 1 if speed >= 0.0 else -1
	for wanted: int in [here, here + ahead, here - ahead]:
		if wanted < 0 or wanted >= Office80NewsPage.frames(reel):
			continue
		if not _slots.any(func(slot: Slot) -> bool: return slot.frame == wanted):
			return wanted
	return -1


func _draw_pages(delta: float) -> void:
	_since_draw += delta
	for i: int in _slots.size():
		var slot := _slots[i]
		if slot.wait > 0:
			slot.wait -= 1
			if slot.wait == 0:
				_tell_slots()
	if state == EMPTY or _since_draw < 0.08 or absf(speed) > 3.2:
		return
	var wanted := _missing()
	if wanted < 0:
		return
	_since_draw = 0.0
	var farthest := _slots[0]
	for slot: Slot in _slots:
		if absi(slot.frame - roundi(frame)) > absi(farthest.frame - roundi(frame)):
			farthest = slot
	if farthest.page != null:
		farthest.page.queue_free()
		farthest.view.remove_child(farthest.page)
	farthest.page = Office80NewsPage.new(reel, wanted)
	farthest.frame = wanted
	farthest.wait = 3
	farthest.view.add_child(farthest.page)
	farthest.view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_tell_slots()


func _tell_slots() -> void:
	var held := Vector3.ONE * -9.0
	for i: int in _slots.size():
		if _slots[i].wait == 0:
			held[i] = _slots[i].frame
	_glass.set_shader_parameter(&"slots", held)


func _show_film(delta: float) -> void:
	var flicker := 1.0 - 0.012 * absf(sin(Time.get_ticks_msec() * 0.031))
	_glass.set_shader_parameter(&"lamp", _lamp_level * _lamp_level * flicker)
	_glass.set_shader_parameter(&"film", state != EMPTY)
	_glass.set_shader_parameter(&"middle", Vector2(frame * _pitch() if state != EMPTY else 0.0, pan))
	_glass.set_shader_parameter(&"view_height", BASE_HEIGHT / zoom)
	_glass.set_shader_parameter(&"blur", focus * focus * 0.05)
	_glass.set_shader_parameter(&"streak", clampf(speed * _pitch() / 45.0, -0.35, 0.35) if absf(speed) > 0.05 and state != EMPTY else 0.0)
	_glass.set_shader_parameter(&"negative", 1.0 if negative else 0.0)
	_lamp.light_energy = 0.38 * _lamp_level * (0.3 if negative and state != EMPTY else 1.0)
	_lens.rotation.y = zoom * 1.1 + focus * 0.8
	if state == EMPTY:
		return
	var turn := speed * delta * 3.0
	_reels[0].rotation.z -= turn
	_reels[1].rotation.z -= turn
	_crank.rotation.z -= turn
	var gone := clampf(frame / Office80NewsPage.frames(reel), 0.0, 1.0)
	for side: int in 2:
		var film := _reels[side].find_child("Film", true, false) as Node3D
		if film != null:
			var full := lerpf(1.0, 0.55, gone if side == 0 else 1.0 - gone)
			film.scale = Vector3(full, 1, full)
	_counter.text = "%04d" % maxi(roundi((frame + 1.0) * 26.0), 0)
	_power.text = "%dX" % roundi(zoom * 18.0)
	var loud := absf(speed)
	if loud > 0.12:
		if not _wind.playing:
			_wind.play()
		_wind.pitch_scale = clampf(0.55 + loud * 0.22, 0.5, 2.0)
		_wind.volume_db = lerpf(-26.0, -9.0, clampf(loud / 3.0, 0.0, 1.0))
	elif _wind.playing:
		_wind.stop()


# What can be seen of it

func _show() -> void:
	for side: int in 2:
		for old: Node in _reels[side].get_children():
			old.queue_free()
			_reels[side].remove_child(old)
		if side == 1 or state != EMPTY:
			_reels[side].add_child(Office80Microfilm.spool(1.0 if side == 0 else 0.4))
	_film.visible = state != EMPTY
	_reel_handle.enabled = state != EMPTY
	if state != EMPTY:
		_reel_handle.prompt = "Take the reel: " + Office80Microfilm.title(reel)
	for old: Node in _pile_at.get_children():
		old.queue_free()
	for i: int in pile.size():
		var carton := Office80Microfilm.box(pile[i])
		_pile_at.add_child(carton)
		carton.position = Vector3(0.006 * ((i * 7) % 3 - 1), (i % 5) * Office80Microfilm.SIZE.y, 0.12 * (i / 5) + 0.004 * ((i * 5) % 3))
		carton.rotation.y = 0.16 * sin(i * 2.4)
	_show_switches()
	_show_film(0.0)


func _show_switches() -> void:
	_switches[0].rotation.x = -0.22 if lamp_on else 0.22
	_switches[1].rotation.x = -0.22 if negative else 0.22


func _show_copies() -> void:
	for old: Node in _tray.get_children():
		old.queue_free()
	for i: int in copies.size():
		_lay_copy(copies[i], i)
	_tray_handle.enabled = not copies.is_empty()


func capture() -> Dictionary:
	_keep_mark()
	return {"reel": reel, "pile": pile.duplicate(), "lamp": lamp_on, "negative": negative, "copies": copies.duplicate(true)}


func restore(saved: Dictionary) -> void:
	if not reel.is_empty():
		_clear()
	pile.assign((saved.get("pile", []) as Array).filter(func(id: String) -> bool: return Office80NewsPage.reels().has(id)))
	negative = saved.get("negative", false)
	lamp_on = saved.get("lamp", false)
	if lamp_on:
		_fan.play()
	else:
		_fan.stop()
	copies.assign(saved.get("copies", []))
	_show_copies()
	var id: String = saved.get("reel", "")
	if Office80NewsPage.reels().has(id):
		_mount(id)
		_recall()
	_show()
