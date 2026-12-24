class_name CathedralOrganConsole
extends Prop
## The console of the great organ: three manuals, pedals, forty-one knobs and one without a name, couplers,
## pistons, a swell and a crescendo pedal, a book of music, and pushes that let the organ play by itself,
## teach, record and repeat. The player sits on +Z. The still woodwork is in tools/floors/cathedral_organ.py.
##
## Others hear about it through Cathedral.news: `organ_note`, `organ_piece`, `organ_quiet` and `organ_swell`.

signal changed

enum { TAPE_DOWN, TAPE_UP, TAPE_STOPS, TAPE_SWELL }

const GROUP := &"cathedral_organ"
const PICTURES := "res://art/pictures/cathedral_organ/"
const PEDAL := 0
const CHOIR := 1
const GREAT := 2
const SWELL := 3
# The middle of each keyboard's front edge: pedals, choir, great, swell.
const KEYS_AT: Array[Vector3] = [Vector3(0, 0.135, 0.64), Vector3(0, 0.76, 0.30), Vector3(0, 0.838, 0.205), Vector3(0, 0.916, 0.11)]
const EYE := Vector3(0, 1.31, 1.0)
const LOOK := Vector3(0, 0.955, 0.0)
const BOOK_EYE := Vector3(0, 1.38, 0.33)
const BOOK_LOOK := Vector3(0, 1.225, -0.14)
const VIEW := 60.0
# The knobs' places on a jamb, the same as in tools/cathedral/organ_pages.py.
const COLUMNS: Array[float] = [-0.116, 0.0, 0.116]
const ROWS: Array[float] = [0.212, 0.150, 0.088, 0.026, -0.044, -0.106, -0.168]
const JAMB := Vector3(0.665, 1.055, -0.02)
const JAMB_TURN := 0.39
const PANEL := Vector2(0.36, 0.53)
const OUT := 0.036 # How far a drawn knob stands out.
const RAIL := Vector3(0, 1.0, -0.012) # Coupler tabs.
const SLIP := Vector3(0, 0.800, 0.210) # Pistons, under the great's keys.
const LEDGE := Vector3(0, 1.076, -0.010) # Pushes, under the book.
const BOOK := Vector3(0, 1.110, -0.108)
const BOOK_LEAN := -0.34
const PAGE := Vector2(0.215, 0.2795)
const SHOES := Vector3(0, 0.27, 0.015)
const PUSHES: Array[String] = ["play", "learn", "record", "hear"]
const OPENINGS: Array[String] = ["contents", "toccata", "canon", "heaven", "adorn", "weep", "saviour", "prelude", "finale", "rejoicing", "passacaglia", "hundredth", "greensleeves", "rose", "praise", "own"]
const NAMES: Array[String] = ["Pedals", "Choir", "Great", "Swell"]
const HINT := "[Z]–[/]  [Q]–[ ] ]  Play      [↑] [↓]  Keyboard      [←] [→]  Octave      [A]  Feet      [Space]  Hold      Click knobs, pushes and the book"
const TAPE_MOST := 6000
const DUTY_NOTES := 12 # Playing this many by hand is playing the organ.
const QUIET := 3.5 # Seconds before the nameless stop answers.
const NEAR := 11.0
const LAST := 8 # Notes it is told.
const GOLD := "#c79a45 r0.35 m0.9"

var engine: CathedralOrganEngine
var keys: Array[CathedralOrganKeys] = []
var roll: CathedralOrganRoll
var station_here: PropStation
## The knobs and couplers that are out, by id.
var drawn: Dictionary[String, bool] = {}
var swell := 0.75
var crescendo := 0 # Steps of the crescendo pedal, 0 to 12.
var opening := 1
var manual := GREAT
var feet := false
## The C that Z plays, for each keyboard.
var bottoms: Array[int] = [36, 48, 48, 48]
var pistons: Array = []
var tape: Array = []
var recording := false

var _held: Array[Dictionary] = [{}, {}, {}, {}] # How many want each key held.
var _told: Dictionary[int, int] = {}
var _by_key: Dictionary[Key, Array] = {} # What each computer key plays: [division, note].
var _latched: Array[Array] = []
var _mouse: Array = []
var _space := false
var _own_stops: Array = [] # The player's registration, while the organ plays by itself.
var _setting := false
var _played := 0
var _last: Array[int] = []
var _since := 0.0
var _record_clock := 0.0
var _swell_goal := -1.0
var _swell_told := -1.0
var _warned := false

var _knobs: MultiMesh
var _knob_ids: Array[String] = []
var _knob_out := PackedFloat32Array()
var _tabs: Array[Node3D] = []
var _buttons: Dictionary[String, Node3D] = {}
var _shoes: Array[Node3D] = []
var _needles: Array[Node3D] = []
var _pages: Array[MeshInstance3D] = []
var _leaf: Node3D
var _leaf_sides: Array[MeshInstance3D] = []
var _turning: Tween
var _controls: Array[Dictionary] = [] # {node, half, what}: a flat place to click, on its node's XY plane.
var _lights: Array[MeshInstance3D] = []
var _letters: Array[Label3D] = []
var _button_lights: Dictionary[String, MeshInstance3D] = {}
var _tip: CathedralOrganTip
var _look := Vector2.ZERO # Radians to the left and up.
var _looking := false
var _reading := false
var _zoom := VIEW
var _gaze := Transform3D.IDENTITY
var _book_handle: Interactable


static func of(node: Node) -> CathedralOrganConsole:
	return node.get_tree().get_first_node_in_group(GROUP) as CathedralOrganConsole if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for id: String in CathedralOrganStops.data().start:
		drawn[id] = true
	for piston: Array in CathedralOrganStops.data().pistons:
		pistons.append((piston[1] as Array).duplicate())
	engine = CathedralOrganEngine.new()
	engine.name = "Engine"
	engine.places[CathedralOrganEngine.ECHO] = Vector3(6.7, -7.7, 21.8) # The echo organ, in the crypt.
	add_child(engine)
	roll = CathedralOrganRoll.new(self)
	for d: int in 4:
		var board := CathedralOrganKeys.new(d == PEDAL)
		board.name = NAMES[d]
		board.position = KEYS_AT[d]
		add_child(board)
		keys.append(board)
	_build_knobs()
	_build_tabs()
	_build_buttons()
	_build_shoes()
	_build_book()
	for i: int in 2:
		_lights.append(part(Blocks.rounded_mesh(Vector3(0.0106, 0.0012, 0.052), 0.0005, "#c03000 r0.6" if i == 0 else "#b87430 r0.6"), Vector3.ZERO))
		_lights[i].visible = false
	station_here = station("Play the great organ", HINT, Vector3(0.95, 0.34, 0.40), Vector3(0, 0.88, 0.16), EYE, LOOK)
	station_here.wants_mouse = true
	station_here.field_of_view = VIEW
	station_here.pressed.connect(_on_pressed)
	station_here.began.connect(_sit)
	station_here.finished.connect(_stand)
	_gaze = _seat_gaze()
	handle("Sit down at the organ", Vector3(1.2, 0.14, 0.3), Vector3(0, 0.53, 0.74), func(by: Player) -> void: station_here.use(by))
	_book_handle = handle("", Vector3(0.42, 0.24, 0.07), BOOK + Vector3(0, 0.17, 0.0), func(_by: Player) -> void: push("play"))
	_show_all(true)
	set_process(false)
	var near := Timer.new()
	near.wait_time = 1.0
	near.autostart = true
	near.timeout.connect(func() -> void:
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_to(global_position) < NEAR:
			engine.warm_up() # The pipes are read while the player comes closer.
			near.queue_free())
	add_child(near)
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(_on_news)
		if here.is_restored:
			_feel_wind()
		else:
			here.restored.connect(_feel_wind)


# --- The parts that move ---------------------------------------------------------------------------------------

func _jamb(side: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -side * JAMB_TURN), Vector3(side * JAMB.x, JAMB.y, JAMB.z))


func _build_knobs() -> void:
	var sides: Array[Array] = [[], []]
	for pair: Array in [[0, SWELL, 0], [0, PEDAL, 12], [1, GREAT, 0], [1, CHOIR, 12]]:
		var ids: Array = (CathedralOrganStops.division(pair[1]).stops as Array).map(func(stop: Dictionary) -> String: return String(stop.id))
		if pair[1] == GREAT:
			ids.append(CathedralOrganStops.NAMELESS)
		(sides[pair[0]] as Array).append_array(ids)
	_knobs = MultiMesh.new()
	_knobs.transform_format = MultiMesh.TRANSFORM_3D
	_knobs.use_colors = true
	var wood := StandardMaterial3D.new() # Each knob has its own color, so that a drawn one is seen from the front.
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.roughness = 0.28
	# One spun piece: the shaft, the turned head, and a shallow face.
	var turned := Shapes.lathe(PackedVector2Array([Vector2(0, -0.045), Vector2(0.0065, -0.045), Vector2(0.0065, 0.004), Vector2(0.0125, 0.007), Vector2(0.0168, 0.013),
			Vector2(0.0168, 0.019), Vector2(0.0125, 0.0245), Vector2(0, 0.0258)]), wood, 14)
	_knobs.mesh = turned
	_knobs.instance_count = 42
	_knobs.custom_aabb = AABB(Vector3(-0.95, 0.7, -0.3), Vector3(1.9, 0.75, 0.6))
	var many := MultiMeshInstance3D.new()
	many.name = "Knobs"
	many.multimesh = _knobs
	many.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	many.visibility_range_end = 10.0
	add_child(many)
	for s: int in 2:
		var frame := _jamb(s * 2.0 - 1.0)
		var plate := _picture("jamb_left" if s == 0 else "jamb_right", PANEL, true)
		plate.transform = frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0022))
		add_child(plate)
		for i: int in (sides[s] as Array).size():
			var id: String = sides[s][i]
			_knob_ids.append(id)
			_knob_out.append(0.0)
			var spot := pivot(frame * _on_jamb(i))
			spot.basis = frame.basis
			_controls.append({"node": spot, "half": Vector2(0.053, 0.026), "what": "stop:" + id})


func _on_jamb(i: int) -> Vector3:
	return Vector3(COLUMNS[i % 3], ROWS[i / 3], 0.004)


func _place_knob(i: int) -> void:
	var frame := _jamb(-1.0 if i < 21 else 1.0)
	var at := frame * (_on_jamb(i % 21) + Vector3(-0.034, 0, _knob_out[i]))
	_knobs.set_instance_color(i, Color("5c3420").lerp(Color("f0dcae"), _knob_out[i] / OUT))
	_knobs.set_instance_transform(i, Transform3D(frame.basis * Basis(Vector3.RIGHT, PI / 2.0), at))


func _picture(id: String, size: Vector2, clear := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(PICTURES + id + ".webp") as Texture2D
	material.roughness = 0.75
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if clear:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.4
	quad.material = material
	node.mesh = quad
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 9.0
	return node


## One of the three rows of engraving in strips.webp.
func _strip(row: int, at: Vector3, tilt := 0.0) -> void:
	var strip := _picture("strips", Vector2(0.8, 0.02), true)
	var material := (strip.mesh as QuadMesh).material as StandardMaterial3D
	material.uv1_scale = Vector3(1, 1.0 / 3.0, 1)
	material.uv1_offset = Vector3(0, row / 3.0, 0)
	strip.position = at
	strip.rotation.x = tilt
	add_child(strip)


func _build_tabs() -> void:
	_strip(0, RAIL + Vector3(0, 0.032, -0.004))
	for i: int in CathedralOrganStops.couplers().size():
		var tab := pivot(RAIL + Vector3((i - 3) * 0.1, 0.002, 0.0))
		rounded(Vector3(0.05, 0.034, 0.012), 0.004, Vector3(0, 0, 0.004), "#e0d5b8 r0.35", tab)
		_tabs.append(tab)
		_controls.append({"node": tab, "half": Vector2(0.046, 0.03), "what": "stop:" + String(CathedralOrganStops.couplers()[i].id)})


func _build_buttons() -> void:
	_strip(1, SLIP + Vector3(0, -0.019, 0.002))
	_strip(2, LEDGE + Vector3(0, -0.019, 0.0015))
	for i: int in 10:
		var what := "piston:%d" % i if i < 8 else "set" if i == 8 else "cancel"
		var button := pivot(SLIP + Vector3((i - 3.5) * 0.06 if i < 8 else -0.33 if i == 8 else 0.33, 0.002, 0.0))
		cylinder(0.0078, 0.014, Vector3(0, 0, 0.003), "#ece2c9 r0.3" if i < 8 else "#8c2f28 r0.35" if i == 9 else "#c79a45 r0.35 m0.9", button).rotation.x = PI / 2.0
		_buttons[what] = button
		_controls.append({"node": button, "half": Vector2(0.024, 0.016), "what": what})
	for i: int in PUSHES.size():
		var button := pivot(LEDGE + Vector3((i - 1.5) * 0.15, 0.003, 0.002))
		rounded(Vector3(0.05, 0.016, 0.014), 0.004, Vector3(0, 0, 0.002), "#ece2c9 r0.3" if i != 2 else "#9c3a30 r0.35", button)
		_buttons[PUSHES[i]] = button
		_controls.append({"node": button, "half": Vector2(0.045, 0.022), "what": "push:" + PUSHES[i]})
	for id: String in ["set", "play", "learn", "record", "hear"]: # A bead lights beside what is on.
		var bead := ball(0.0038, _buttons[id].position + Vector3(0.034 if id != "set" else 0.018, 0.001, 0.004), "#ffb347 g4" if id != "record" else "#ff5a3c g4")
		bead.visible = false
		_button_lights[id] = bead


func _build_shoes() -> void:
	for i: int in 2:
		var shoe := pivot(SHOES + Vector3(i * 0.17 - 0.085, 0, 0))
		rounded(Vector3(0.125, 0.02, 0.27), 0.007, Vector3(0, 0.0, 0), "#33231a r0.6", shoe)
		for j: int in 7:
			box(Vector3(0.108, 0.004, 0.006), Vector3(0, 0.012, (j - 3) * 0.036), "#15100d r0.9", shoe)
		_shoes.append(shoe)
		var top := pivot(Vector3(0, 0.012, 0), shoe)
		top.rotation.x = -PI / 2.0
		_controls.append({"node": top, "half": Vector2(0.063, 0.135), "what": "shoe:%d" % i})
		# A dial for each, beside the book.
		var dial := pivot(Vector3((i * 2 - 1) * 0.325, 1.2, -0.088))
		dial.rotation.x = -0.2
		cylinder(0.038, 0.008, Vector3.ZERO, GOLD, dial).rotation.x = PI / 2.0
		cylinder(0.033, 0.009, Vector3(0, 0, 0.0004), "#efe6cf r0.5", dial).rotation.x = PI / 2.0
		words("SWELL" if i == 0 else "CRESC.", 0.0075, Vector3(0, -0.017, 0.0056), Color("3a2c22"), "serif_bold", dial).visibility_range_end = 4.0
		var needle := pivot(Vector3(0, -0.004, 0.0065), dial)
		box(Vector3(0.0016, 0.026, 0.001), Vector3(0, 0.012, 0), "#7d1d2a r0.5", needle)
		ball(0.003, Vector3.ZERO, GOLD, needle)
		_needles.append(needle)


func _build_book() -> void:
	var book := pivot(BOOK)
	book.name = "Book"
	book.rotation.x = BOOK_LEAN
	rounded(Vector3(PAGE.x * 2.0 + 0.016, PAGE.y + 0.012, 0.008), 0.003, Vector3(0, PAGE.y / 2.0, -0.004), "cathedral_cobalt_loose", book)
	for side: int in 2: # The block of paper under each page.
		box(Vector3(PAGE.x, PAGE.y - 0.002, 0.006), Vector3((side - 0.5) * PAGE.x, PAGE.y / 2.0, 0.003), "#cfc2a0 r0.95", book)
	for side: int in 2:
		var page := _page(side)
		page.position = Vector3((side - 0.5) * PAGE.x, PAGE.y / 2.0, 0.0068)
		book.add_child(page)
		_pages.append(page)
	_leaf = pivot(Vector3(0, PAGE.y / 2.0, 0.0078), book)
	for side: int in 2:
		var face := _page(1 - side) # Its front is a right-hand page, and its back a left-hand one.
		face.position = Vector3(PAGE.x / 2.0, 0, 0.0002 if side == 0 else -0.0002)
		face.rotation.y = 0.0 if side == 0 else PI
		_leaf.add_child(face)
		_leaf_sides.append(face)
	_leaf.visible = false
	var spot := pivot(Vector3(0, PAGE.y / 2.0, 0.008), book)
	_controls.append({"node": spot, "half": Vector2(PAGE.x, PAGE.y / 2.0), "what": "book"})


func _page(side: int) -> MeshInstance3D:
	var page := _picture("contents", PAGE)
	var material := (page.mesh as QuadMesh).material as StandardMaterial3D
	material.uv1_scale = Vector3(0.5, 1, 1)
	material.uv1_offset = Vector3(0.5 * side, 0, 0)
	material.emission_enabled = true # Enough to read by, as documents have.
	material.emission_texture = material.albedo_texture
	material.emission_energy_multiplier = 0.14
	page.visibility_range_end = 14.0
	return page


func _print(page: MeshInstance3D, id: String) -> void:
	var material := (page.mesh as QuadMesh).material as StandardMaterial3D
	material.albedo_texture = load(PICTURES + id + ".webp") as Texture2D
	material.emission_texture = material.albedo_texture


func _show_all(instant := false) -> void:
	_show_stops(instant)
	_show_swell()
	for page: MeshInstance3D in _pages:
		_print(page, OPENINGS[opening])
	_show_lights()


## Knobs and tabs slide to where they belong, and the engine hears of it.
func _show_stops(instant := false) -> void:
	var now := with_crescendo()
	engine.set_drawn(now)
	var here := Cathedral.of(self)
	if here != null:
		here.memory["organ_nameless"] = drawn.has(CathedralOrganStops.NAMELESS)
	for i: int in _knob_ids.size():
		var goal := OUT if drawn.has(_knob_ids[i]) else 0.0
		if instant:
			_knob_out[i] = goal
			_place_knob(i)
		elif not is_equal_approx(_knob_out[i], goal):
			create_tween().tween_method(func(at: float) -> void:
				_knob_out[i] = at
				_place_knob(i), _knob_out[i], goal, 0.11 + 0.002 * (i % 21)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	for i: int in _tabs.size():
		var turn := 0.3 if drawn.has(String(CathedralOrganStops.couplers()[i].id)) else -0.3
		if instant:
			_tabs[i].rotation.x = turn
		elif not is_equal_approx(_tabs[i].rotation.x, turn):
			create_tween().tween_property(_tabs[i], ^"rotation:x", turn, 0.08)
	_show_keys()
	changed.emit()


func _show_swell() -> void:
	engine.set_box(swell)
	_shoes[0].rotation.x = lerpf(0.95, 0.25, swell)
	_shoes[1].rotation.x = lerpf(0.95, 0.25, crescendo / 12.0)
	_needles[0].rotation.z = lerpf(1.3, -1.3, swell)
	_needles[1].rotation.z = lerpf(1.3, -1.3, crescendo / 12.0)
	if absf(swell - _swell_told) > 0.02:
		_swell_told = swell
		var here := Cathedral.of(self)
		if here != null and station_here != null: # Not while the floor is still being put together.
			here.tell(&"organ_swell", {"open": swell})


func _show_lights() -> void:
	_button_lights["set"].visible = _setting
	_button_lights["play"].visible = roll.mode == CathedralOrganRoll.Mode.PLAY
	_button_lights["learn"].visible = roll.mode == CathedralOrganRoll.Mode.LEARN
	_button_lights["hear"].visible = roll.mode == CathedralOrganRoll.Mode.HEAR
	_button_lights["record"].visible = recording
	var title := title_of(opening)
	if _book_handle != null:
		_book_handle.prompt = "Stop the organ" if roll.mode != CathedralOrganRoll.Mode.REST else "Have the organ play \"%s\"" % title if not title.is_empty() else "Turn to a piece"
	for i: int in 2:
		var note := roll.wanted_note(i)
		var d := roll.learning_division() if note >= 0 else 0
		_lights[i].visible = note >= CathedralOrganKeys.LOW and note <= keys[d].high
		if _lights[i].visible:
			_lights[i].position = keys[d].position + keys[d].top(note, _reach(d, note, 0.05))
			_lights[i].scale = Vector3.ONE * (2.2 if d == PEDAL else 1.0)


## How far behind a key's front its light or letter lies. The bench hides the front of the long pedals.
func _reach(d: int, note: int, on_manual: float) -> float:
	return on_manual if d != PEDAL else 0.05 if PianoKeys.is_black(note) else 0.27


## Keys go down where they are pressed, and where a coupler pulls them.
func _show_keys() -> void:
	for d: int in 4:
		var notes := engine.notes_of(d)
		for note: int in range(CathedralOrganKeys.LOW, keys[d].high + 1):
			keys[d].set_down(note, notes.has(note))


## A press of a button that springs back.
func _nudge(button: Node3D) -> void:
	var home := button.get_meta(&"home", button.position) as Vector3
	button.set_meta(&"home", home)
	button.position = home + Vector3(0, 0, -0.005)
	create_tween().tween_property(button, ^"position", home, 0.18)


# --- Keys ------------------------------------------------------------------------------------------------------

## Holds a key of a division (0 pedal, 1 choir, 2 great, 3 swell). False if there is none such.
func press(d: int, note: int) -> bool:
	if note < CathedralOrganKeys.LOW or note > keys[d].high:
		return false
	_held[d][note] = int(_held[d].get(note, 0)) + 1
	if _held[d][note] == 1:
		engine.warm_up()
		engine.set_key(d, note, true)
		_show_keys()
		_tell_note(note, true)
	return true


func release(d: int, note: int) -> void:
	if not _held[d].has(note):
		return
	_held[d][note] -= 1
	if _held[d][note] <= 0:
		_held[d].erase(note)
		engine.set_key(d, note, false)
		_show_keys()
		_tell_note(note, false)


func is_held(d: int, note: int) -> bool:
	return _held[d].has(note)


func _tell_note(note: int, down: bool) -> void:
	_told[note] = int(_told.get(note, 0)) + (1 if down else -1)
	var here := Cathedral.of(self)
	if here != null and _told[note] == (1 if down else 0):
		here.tell(&"organ_note", {"note": note, "down": down})
	if _told[note] <= 0:
		_told.erase(note)


## The player's own playing, by hand.
func player_down(d: int, note: int) -> bool:
	if not press(d, note):
		return false
	_write([TAPE_DOWN, d, note])
	_since = 0.0
	_last.append(note)
	if _last.size() > LAST:
		_last.pop_front()
	if roll.answer(note):
		_show_lights()
		_reach_next()
	if engine.wind < 0.1 and engine.pressure < 0.5:
		sound("cathedral_organ_key", KEYS_AT[d], -8.0, randf_range(0.94, 1.06))
		if not _warned:
			_warned = true
			Captions.say(self, "Only the click of the keys. The organ has no wind. The blower is far below, in the crypt.", 5.0)
	else:
		sound("cathedral_organ_key", KEYS_AT[d], -25.0 if d != PEDAL else -19.0, randf_range(0.94, 1.06) * (0.7 if d == PEDAL else 1.0))
		_played += 1
		if _played == DUTY_NOTES:
			Cathedral.keep(self, "organ")
	set_process(true)
	return true


func player_up(d: int, note: int) -> void:
	release(d, note)
	_write([TAPE_UP, d, note])
	_since = 0.0


# --- Stops -----------------------------------------------------------------------------------------------------

func with_crescendo() -> Dictionary[String, bool]:
	var now := drawn.duplicate() as Dictionary[String, bool]
	for i: int in crescendo:
		for id: String in CathedralOrganStops.data().crescendo[i]:
			now[id] = true
	return now


## Draws a stop or coupler, or puts it in.
func draw_stop(id: String, out: bool) -> void:
	if drawn.has(id) == out:
		return
	if out:
		drawn[id] = true
	else:
		drawn.erase(id)
	var knob := _knob_ids.find(id)
	var at := (_jamb(-1.0 if knob < 21 else 1.0) * _on_jamb(knob % 21)) if knob >= 0 else RAIL
	sound("cathedral_organ_draw" if out else "cathedral_organ_push", at, -9.0, randf_range(0.95, 1.05))
	if id == CathedralOrganStops.NAMELESS and out:
		_last.clear()
		Captions.say(self, "Nothing up here answers to it. Somewhere below, a shutter opens.", 4.0)
	_show_stops()
	_write([TAPE_STOPS, drawn.keys()])


func draw_all(ids: Array) -> void:
	var now: Dictionary[String, bool] = {}
	for id: Variant in ids:
		if String(id) == CathedralOrganStops.NAMELESS or not CathedralOrganStops.one(String(id)).is_empty():
			now[String(id)] = true
	if now.size() == drawn.size() and now.keys().all(func(id: String) -> bool: return drawn.has(id)):
		return
	drawn = now
	sound("cathedral_organ_action", JAMB * Vector3(0, 1, 1), -9.0, randf_range(0.96, 1.04))
	_show_stops()
	_write([TAPE_STOPS, drawn.keys()])


## The nameless stop stays as the player left it.
func draw_for_roll(ids: Array) -> void:
	draw_all(ids + ([CathedralOrganStops.NAMELESS] if drawn.has(CathedralOrganStops.NAMELESS) else []))


func use_piston(i: int) -> void:
	_nudge(_buttons["piston:%d" % i])
	sound("cathedral_organ_push", SLIP, -10.0, 1.25)
	if _setting:
		pistons[i] = drawn.keys()
		_setting = false
		_show_lights()
		_say_hint("Piston %d will bring these stops back" % (i + 1))
	else:
		draw_all(pistons[i])


func set_swell(now: float) -> void:
	swell = clampf(now, 0.0, 1.0)
	_show_swell()
	_write([TAPE_SWELL, snappedf(swell, 0.01)])


func glide_swell(goal: float) -> void:
	_swell_goal = goal
	set_process(true)


func set_crescendo(now: int) -> void:
	now = clampi(now, 0, 12)
	if now == crescendo:
		return
	crescendo = now
	_show_swell()
	_show_stops()
	_write([TAPE_STOPS, with_crescendo().keys()])


# --- The book and the pushes -----------------------------------------------------------------------------------

func title_of(i: int) -> String:
	if OPENINGS[i] == "own":
		return "your own"
	return String(CathedralOrganRoll.piece(OPENINGS[i]).get("title", ""))


func turn_to(i: int) -> void:
	i = clampi(i, 0, OPENINGS.size() - 1)
	if i == opening:
		return
	if roll.mode != CathedralOrganRoll.Mode.REST:
		stop_roll()
	var forward := i > opening
	var before := OPENINGS[opening]
	opening = i
	sound("cathedral_organ_page", BOOK + Vector3(0, 0.15, 0), -8.0, randf_range(0.93, 1.07))
	if _turning != null:
		_turning.kill()
	var after := OPENINGS[opening]
	# The leaf shows the old page on one side and the new one on the other.
	_print(_leaf_sides[0], before if forward else after)
	_print(_leaf_sides[1], after if forward else before)
	_print(_pages[0], before if forward else after)
	_print(_pages[1], after if forward else before)
	_leaf.visible = true
	_leaf.rotation.y = 0.0 if forward else -PI
	_turning = create_tween()
	_turning.tween_property(_leaf, ^"rotation:y", -PI if forward else 0.0, 0.42).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(func() -> void:
		_leaf.visible = false
		for page: MeshInstance3D in _pages:
			_print(page, OPENINGS[opening]))
	_show_lights()


## "play", "learn", "record" or "hear".
func push(what: String) -> void:
	_nudge(_buttons[what])
	sound("cathedral_organ_push", LEDGE, -9.0, 1.1)
	var was := roll.mode
	if what != "record":
		stop_roll()
	match what:
		"play":
			if was == CathedralOrganRoll.Mode.PLAY or was != CathedralOrganRoll.Mode.REST and not station_here.in_use():
				return
			if OPENINGS[opening] == "own":
				push("hear")
			elif opening == 0:
				turn_to(1)
			else:
				play_piece(OPENINGS[opening])
		"learn":
			if was != CathedralOrganRoll.Mode.LEARN:
				learn_piece(OPENINGS[opening])
		"hear":
			if was == CathedralOrganRoll.Mode.HEAR:
				return
			if recording:
				push("record")
			_begin_roll()
			if roll.hear(tape):
				_say_hint("What you played")
			else:
				_end_roll()
				_say_hint("Nothing is recorded yet. Press RECORD and play")
		"record":
			recording = not recording
			if recording:
				tape.clear()
				_record_clock = 0.0
				_write([TAPE_STOPS, with_crescendo().keys()])
				_write([TAPE_SWELL, swell])
				_say_hint("Recording. Press RECORD again when you are done")
				set_process(true)
			else:
				_say_hint("Recorded. HEAR plays it back")
	_show_lights()


func play_piece(id: String) -> bool:
	stop_roll()
	_begin_roll()
	if not roll.play(id):
		_end_roll()
		return false
	var data := CathedralOrganRoll.piece(id)
	Captions.say(self, "%s. %s" % [data.title, String(data.composer).trim_suffix(".")], 4.0)
	_tell_piece(id, true)
	_show_lights()
	return true


func learn_piece(id: String) -> bool:
	stop_roll()
	_begin_roll()
	if not roll.learn(id):
		_end_roll()
		_say_hint("There is no lesson for this one. Try pages 2, 4 or 22 to 28")
		return false
	manual = roll.learning_division()
	feet = manual == PEDAL
	_say_hint("%s.   Press the key that lights" % roll.data.learn.name)
	_reach_next()
	_show_letters()
	_show_lights()
	return true


func _begin_roll() -> void:
	_own_stops = with_crescendo().keys()
	crescendo = 0
	engine.warm_up()
	set_process(true)


## Puts the player's stops back once the organ is done.
func _end_roll() -> void:
	if not _own_stops.is_empty():
		draw_for_roll(_own_stops.filter(func(id: String) -> bool: return id != CathedralOrganStops.NAMELESS))
	_own_stops = []
	_swell_goal = -1.0
	_show_lights()


func stop_roll() -> void:
	if roll.mode == CathedralOrganRoll.Mode.REST:
		return
	var id := roll.id
	roll.stop()
	_tell_piece(id, false)
	_end_roll()


func roll_ended() -> void:
	_tell_piece(roll.id, false)
	if not roll.data.is_empty() and roll.step > 0:
		Cathedral.keep(self, "organ")
		Captions.say(self, "All of it. The room holds the last chord a little longer.", 4.0)
	_end_roll()


func _tell_piece(id: String, playing: bool) -> void:
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"organ_piece", {"id": id, "playing": playing})


## Keeps the next key to learn within reach of the computer's keys.
func _reach_next() -> void:
	var note := roll.wanted_note()
	if note < 0:
		return
	var d := roll.learning_division()
	var last := bottoms[d] + (16 if d == PEDAL else 31)
	if note < bottoms[d] or note > last:
		bottoms[d] = clampi(note - posmod(note, 12) - (12 if d != PEDAL and note - posmod(note, 12) - 12 >= 36 else 0), 36, 72)
		_show_letters()


func _write(event: Array) -> void:
	if recording and tape.size() < TAPE_MOST and roll.mode == CathedralOrganRoll.Mode.REST:
		tape.append([snappedf(_record_clock, 0.001)] + event)


# --- Sitting at it ---------------------------------------------------------------------------------------------

func _sit() -> void:
	_warned = false
	_look = Vector2.ZERO
	_reading = false
	_zoom = VIEW
	_gaze = _seat_gaze()
	engine.warm_up()
	_feel_wind()
	if _tip == null:
		_tip = CathedralOrganTip.new()
		add_child(_tip)
	_show_letters()
	set_process(true)


func _stand() -> void:
	for code: Key in _by_key.keys():
		player_up(_by_key[code][0], _by_key[code][1])
	_by_key.clear()
	_space = false
	_drop_latched()
	_move_mouse([])
	_looking = false
	if roll.mode == CathedralOrganRoll.Mode.LEARN:
		stop_roll()
	if recording:
		push("record")
	_tip.say("")
	_show_letters()


func _seat_gaze() -> Transform3D:
	var from := BOOK_EYE if _reading else EYE
	var to := BOOK_LOOK if _reading else LOOK
	if feet and not _reading: # Leaning forward, or the bench is in the way.
		from.z -= 0.18
	var gaze := Transform3D(Basis.IDENTITY, from).looking_at(to)
	var down := 0.42 if feet and not _reading else 0.0 # With the feet on, look down past the choir's keys.
	gaze.basis = Basis(Vector3.UP, _look.x) * gaze.basis * Basis(Vector3.RIGHT, _look.y - down)
	return gaze


func _on_pressed(event: InputEvent) -> void:
	set_process(true)
	var key := event as InputEventKey
	if key != null and not key.echo:
		_on_key(key.physical_keycode, key.pressed)
	var click := event as InputEventMouseButton
	if click != null:
		match click.button_index:
			MOUSE_BUTTON_RIGHT:
				_looking = click.pressed
			MOUSE_BUTTON_WHEEL_UP when click.pressed:
				_zoom = maxf(_zoom - 5.0, 24.0)
			MOUSE_BUTTON_WHEEL_DOWN when click.pressed:
				_zoom = minf(_zoom + 5.0, VIEW)
			MOUSE_BUTTON_LEFT:
				_on_click(click.position, click.pressed)
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _looking:
			_look = Vector2(clampf(_look.x - motion.relative.x * 0.003, -2.6, 2.6), clampf(_look.y - motion.relative.y * 0.003, -0.9, 1.35))
		elif not _mouse.is_empty():
			var under := _key_under(motion.position)
			if not under.is_empty() and under != _mouse:
				_move_mouse(under)
		else:
			_tip.say(_describe(_control_under(motion.position)))


func _on_click(at: Vector2, pressed: bool) -> void:
	if not pressed:
		_move_mouse([])
		return
	var spot := _control_under(at)
	var under := _key_under(at)
	if not under.is_empty() and (spot.is_empty() or float(under[2]) < float(spot.far)):
		_move_mouse(under)
	elif not spot.is_empty():
		_use_control(spot.what, spot.point)
	elif _reading:
		_reading = false


func _use_control(what: String, point: Vector2) -> void:
	var id := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"stop":
			draw_stop(id, not drawn.has(id))
		"piston":
			use_piston(int(id))
		"set":
			_nudge(_buttons["set"])
			_setting = not _setting
			sound("cathedral_organ_push", SLIP, -10.0, 0.9)
			_say_hint("Press a piston to keep these stops on it" if _setting else "")
			_show_lights()
		"cancel":
			_nudge(_buttons["cancel"])
			crescendo = 0
			_show_swell()
			draw_all([])
		"push":
			push(id)
		"shoe":
			var forward := point.y > 0.0 # Press the toe to open, the heel to close.
			if id == "0":
				glide_swell(clampf(swell + (0.25 if forward else -0.25), 0.0, 1.0))
			else:
				set_crescendo(crescendo + (1 if forward else -1))
		"book":
			if not _reading:
				_reading = true
				_say_hint("Click a page to turn it.   Click beside the book to sit back")
			elif opening == 0 and point.x > 0.0:
				var line := roundi(((0.5 - point.y / PAGE.y) * 936.0 - 150.0) / 51.0)
				turn_to(clampi(line, 0, 13) + 1)
			else:
				turn_to(opening + (1 if point.x > 0.0 else -1))


func _describe(spot: Dictionary) -> String:
	if spot.is_empty():
		return ""
	var what := String(spot.what)
	var id := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"stop":
			var stop := CathedralOrganStops.one(id)
			return "" if id == CathedralOrganStops.NAMELESS else CathedralOrganStops.title(id) + ("   " + NAMES[int(stop.division)] if stop.has("division") else "")
		"piston":
			var names: Array = CathedralOrganStops.data().pistons
			return "Piston %d" % (int(id) + 1) + ("   " + String(names[int(id)][0]) if _same(pistons[int(id)], names[int(id)][1]) else "   Yours")
		"set":
			return "Set: keep the drawn stops on a piston"
		"cancel":
			return "Cancel: all stops in"
		"push":
			return {"play": "The organ plays the open page", "learn": "The next key lights, and the organ waits for you", "record": "Record what you play", "hear": "Hear your recording"}[id]
		"shoe":
			return "Swell pedal" if id == "0" else "Crescendo pedal: adds every stop, step by step"
		"book":
			return "" if _reading else "The organ book"
	return ""


static func _same(a: Array, b: Array) -> bool:
	return a.size() == b.size() and a.all(func(id: String) -> bool: return id in b)


func _say_hint(text: String) -> void:
	if station_here.in_use():
		station_here.say_hint(text)


func _on_key(code: Key, pressed: bool) -> void:
	if not pressed:
		if code == KEY_SPACE:
			_space = false
			_drop_latched()
		elif _by_key.has(code):
			if _space:
				_latched.append(_by_key[code])
			else:
				player_up(_by_key[code][0], _by_key[code][1])
			_by_key.erase(code)
		return
	match code:
		KEY_SPACE:
			_space = true
		KEY_UP:
			_choose(mini(manual + 1, SWELL))
		KEY_DOWN:
			_choose(maxi(manual - 1, PEDAL))
		KEY_LEFT, KEY_RIGHT:
			var most := 60 if manual == PEDAL else 72
			bottoms[manual] = clampi(bottoms[manual] + (12 if code == KEY_RIGHT else -12), 36, most)
			_show_letters()
		KEY_A:
			feet = not feet
			_say_hint("Both feet on: the lower row plays the pedals" if feet else "Feet off")
			_show_letters()
		KEY_ENTER, KEY_KP_ENTER:
			push("play")
		KEY_K:
			push("learn")
		KEY_F:
			push("record")
		KEY_APOSTROPHE:
			push("hear")
		KEY_BACKSPACE:
			_use_control("cancel", Vector2.ZERO)
		KEY_HOME:
			set_crescendo(crescendo + 1)
		KEY_END:
			set_crescendo(crescendo - 1)
		_:
			if code >= KEY_F2 and code <= KEY_F9:
				use_piston(code - KEY_F2)
			elif code >= KEY_KP_1 and code <= KEY_KP_8:
				use_piston(code - KEY_KP_1)
			else:
				var at := key_for(code)
				if not at.is_empty() and not _by_key.has(code) and player_down(at[0], at[1]):
					_by_key[code] = at


func _choose(d: int) -> void:
	manual = d
	if d == PEDAL:
		feet = true
	_say_hint(NAMES[d])
	_show_letters()


## What a computer key plays: [division, note], or nothing.
func key_for(code: Key) -> Array:
	var low := PianoStation.LOWER.find(code)
	if low >= 0:
		var d := PEDAL if feet else manual
		return [d, bottoms[d] + low] if bottoms[d] + low <= keys[d].high else []
	var up := PianoStation.UPPER.find(code)
	if up >= 0:
		var note := bottoms[manual] + 12 + up
		return [manual, note] if note <= keys[manual].high else []
	return []


func _drop_latched() -> void:
	for at: Array in _latched:
		player_up(at[0], at[1])
	_latched.clear()


## Writes the computer's letters on the keys they play.
func _show_letters() -> void:
	for letter: Label3D in _letters:
		letter.visible = false
	if not station_here.in_use():
		return
	var i := 0
	for code: Key in PianoStation.LOWER + PianoStation.UPPER:
		var at := key_for(code)
		if at.is_empty():
			continue
		if i >= _letters.size():
			var made := words("", 0.0095, Vector3.ZERO, Color("5a4a3a"), "sign")
			made.rotation.x = -PI / 2.0
			_letters.append(made)
		var letter := _letters[i]
		i += 1
		var board := keys[at[0]]
		var black := PianoKeys.is_black(at[1])
		letter.text = letter_of(code)
		letter.pixel_size = (0.03 if at[0] == PEDAL else 0.016 if not black else 0.0115) / 64.0
		letter.modulate = Color("d8c8a8") if black else Color("4a3a2c") if at[0] != PEDAL else Color("2a1c12")
		letter.position = board.position + board.top(at[1], _reach(at[0], at[1], 0.015 if not black else 0.018)) + Vector3(0, 0.0004, 0)
		letter.visible = true


static func letter_of(code: Key) -> String:
	var here := DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name() != "headless" else code
	var text := OS.get_keycode_string(here if here != KEY_NONE else code)
	return {"Comma": ",", "Period": ".", "Slash": "/", "Semicolon": ";", "BracketLeft": "[", "BracketRight": "]", "Equal": "="}.get(text, text)


func _move_mouse(under: Array) -> void:
	if not _mouse.is_empty():
		player_up(_mouse[0], _mouse[1])
	_mouse = []
	if not under.is_empty() and player_down(under[0], under[1]):
		_mouse = under


## The key under the mouse: [division, note, how far off].
func _key_under(at: Vector2) -> Array:
	var camera := get_viewport().get_camera_3d()
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var best: Array = []
	for d: int in 4:
		var hit: Variant = Plane(keys[d].global_basis.y.normalized(), keys[d].global_position).intersects_ray(from, way)
		if hit == null:
			continue
		var note := keys[d].note_at(keys[d].to_local(hit))
		var far := from.distance_to(hit)
		if note >= 0 and (best.is_empty() or far < float(best[2])):
			best = [d, note, far]
	return best


## The knob, button or page under the mouse: {what, point, far}.
func _control_under(at: Vector2) -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var best: Dictionary = {}
	for spot: Dictionary in _controls:
		var node: Node3D = spot.node
		var hit: Variant = Plane(node.global_basis.z.normalized(), node.global_position).intersects_ray(from, way)
		if hit == null:
			continue
		var point := node.to_local(hit)
		var half: Vector2 = spot.half
		var far := from.distance_to(hit)
		if absf(point.x) <= half.x and absf(point.y) <= half.y and (best.is_empty() or far < float(best.far)):
			best = {"what": spot.what, "point": Vector2(point.x, point.y), "far": far}
	return best


# --- Every frame while it is used ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var used := station_here.in_use()
	if used:
		if Input.is_physical_key_pressed(KEY_PAGEUP) or Input.is_physical_key_pressed(KEY_PAGEDOWN):
			_swell_goal = -1.0
			set_swell(swell + delta * (0.7 if Input.is_physical_key_pressed(KEY_PAGEUP) else -0.7))
		_gaze = _gaze.interpolate_with(_seat_gaze(), 1.0 - exp(-delta * 9.0))
		station_here.view.transform = Transform3D(_gaze.basis, _gaze.origin - station_here.position)
		station_here.field_of_view = lerpf(station_here.field_of_view, _zoom, 1.0 - exp(-delta * 9.0))
	if _swell_goal >= 0.0:
		set_swell(move_toward(swell, _swell_goal, delta * 0.4))
		if is_equal_approx(swell, _swell_goal):
			_swell_goal = -1.0
	if recording:
		_record_clock += delta
	if roll.mode != CathedralOrganRoll.Mode.REST:
		var step := roll.step
		roll.advance(delta)
		if roll.step != step:
			_show_lights()
	var held := _by_key.size() + _latched.size() + _mouse.size()
	if held == 0 and roll.mode == CathedralOrganRoll.Mode.REST and not _last.is_empty():
		_since += delta
		if _since > QUIET:
			var here := Cathedral.of(self)
			if here != null and drawn.has(CathedralOrganStops.NAMELESS) and engine.wind > 0.1:
				here.tell(&"organ_quiet", {"notes": _last.duplicate()})
			_last.clear()
	if not used and held == 0 and not recording and roll.mode == CathedralOrganRoll.Mode.REST and _last.is_empty() and _swell_goal < 0.0:
		set_process(false)


# --- News and memory -------------------------------------------------------------------------------------------

## The blower is on until the works below say otherwise.
func _feel_wind() -> void:
	var here := Cathedral.of(self)
	if here == null:
		return
	var on := bool(here.memory.get("wind", true))
	# Reservoirs that are nearly empty give less than they should.
	engine.set_wind(lerpf(0.72, 1.0, smoothstep(0.2, 0.5, float(here.memory.get("pipes_air", 1.0)))) if on else 0.0)


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what == &"wind":
		_feel_wind()


func capture() -> Variant:
	var own: Array = _own_stops if not _own_stops.is_empty() else drawn.keys()
	return {"drawn": own, "nameless": drawn.has(CathedralOrganStops.NAMELESS), "pistons": pistons, "swell": swell, "opening": opening, "tape": tape}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	stop_roll()
	drawn.clear()
	for id: Variant in saved.get("drawn", []):
		if not CathedralOrganStops.one(String(id)).is_empty():
			drawn[String(id)] = true
	if bool(saved.get("nameless", false)):
		drawn[CathedralOrganStops.NAMELESS] = true
	var kept: Array = saved.get("pistons", [])
	for i: int in mini(kept.size(), pistons.size()):
		pistons[i] = kept[i]
	swell = float(saved.get("swell", swell))
	opening = clampi(int(saved.get("opening", opening)), 0, OPENINGS.size() - 1)
	tape = saved.get("tape", [])
	_show_all(true)
