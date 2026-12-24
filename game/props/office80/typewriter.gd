extends Office80PaperProp
## The Corvane electric typewriter. The player types on their own keyboard and a
## spinning ball strikes each letter onto real paper. Nothing can be erased.
##
## The origin is where it rests on the desk.

## What is already typed. "@ivy" and the like pick a page from
## data/office80/typing.json. Empty leaves a clean sheet, "none" no paper.
@export_multiline var opening := "@ivy"

const PAGES := "res://data/office80/typing.json"
const HINT := "Type.   [Enter] Return   [Bksp] Back up   [Del] White out   [F2] Ribbon   [F3] Paper   [Arrows] Move"
const SHEET := Vector2(0.21, 0.28)
const DOT := 0.21 / 800.0 # One dot of a drawn page, in meters.
const PLATEN := Vector3(0, 0.134, -0.087)
const PLATEN_RADIUS := 0.019
const STRIKE_ANGLE := 0.42 # Where on the platen letters land, up from straight ahead.
const LEAVE_ANGLE := 0.52
const REST := Vector3(0, -0.013, 0.007) # Where the ball waits, from where it strikes.
const LATER := 45.0 # Seconds away before anyone else gets to type.
const VISITED := "office80.typewriter_answered"
const UNIT := 0.0186
const ROWS: Array = [
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "back:1.7"],
	["tab:1.5", "q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[", "]:1.2"],
	["lock:1.75", "a", "s", "d", "f", "g", "h", "j", "k", "l", ";", "'", "return:1.95"],
	["shift:2.25", "z", "x", "c", "v", "b", "n", "m", ",", ".", "/", "shift:1.45", "correct:1"],
	["space:8"],
]
const CODES: Dictionary[int, String] = {
	KEY_MINUS: "-", KEY_EQUAL: "=", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_SEMICOLON: ";",
	KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_SPACE: "space", KEY_TAB: "tab",
	KEY_ENTER: "return", KEY_KP_ENTER: "return", KEY_BACKSPACE: "back", KEY_DELETE: "correct", KEY_CAPSLOCK: "lock",
}
## Signs on the ball that a modern keyboard has other uses for.
const SWAPS: Dictionary[String, String] = {"[": "½", "{": "¼", "]": "¢", "}": "°", "^": "¢"}
const BALL := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890-=;,./½!@#$%&*()_+:?\"'°¢"

var typed: Office80TypedSheet
var _by_player := false
var _station: PropStation
var _view: Transform3D
var _keys: Office80Keys
var _paper: MeshInstance3D
var _drawing: SubViewport
var _page: Office80TypedPage
var _ink: StandardMaterial3D
var _platen: Node3D
var _bail: Node3D
var _carrier: Node3D
var _ball_arm: Node3D
var _ball: MeshInstance3D
var _switch: Node3D
var _light: MeshInstance3D
var _motor: AudioStreamPlayer3D
var _shown_line := 0.0
var _drawn_line := -100.0
var _hit := 0.0
var _left_at := -1.0
var _told_full := false

static var _pages: Dictionary = {}


func _ready() -> void:
	_build_carrier()
	_build_keys()
	_build_paper()
	_light = box(Vector3(0.008, 0.003, 0.012), Vector3(0.186, 0.066, 0.153), "#4a1208 r0.3")
	_light.rotation.x = 0.35
	_motor = loop("loop_office80_motor", Vector3(0, 0.1, -0.05), -26.0, 7.0)
	words("Corvane", 0.013, Vector3(-0.158, 0.1165, 0.0275), Color("3a2c22"), "round").rotation.x = -0.75
	words("Electric 80", 0.007, Vector3(0.165, 0.1165, 0.0275), Color("6b5d49"), "sign").rotation.x = -0.75
	words("0        10        20        30        40", 0.0068, Vector3(0, 0.1339, -0.0095), Color("d8ceb4"), "sign").rotation.x = -1.67
	_station = station("Type", HINT, Vector3(0.42, 0.1, 0.17), Vector3(0, 0.09, 0.11), Vector3(0, 0.475, 0.335), Vector3(0, 0.135, 0.012))
	_station.field_of_view = 47.0
	_view = _station.view.transform
	_station.pressed.connect(_key)
	_station.began.connect(_begin)
	_station.finished.connect(_stop)
	live_handle(_paper_prompt, Vector3(0.24, 0.2, 0.1), Vector3(0, 0.25, -0.1), _use_paper)
	remember()
	typed = opening_sheet(opening)
	_show_sheet()
	set_process(false)


## The sheet a machine starts with, or null for none.
static func opening_sheet(from: String) -> Office80TypedSheet:
	if from == "none":
		return null
	if from.begins_with("@"):
		if _pages.is_empty():
			_pages = Building.read_json(PAGES)
		from = "\n".join(PackedStringArray(_pages.get(from.substr(1), [])))
	return Office80TypedSheet.from_text(from)


func capture() -> Dictionary:
	return {"sheet": typed.capture() if typed != null else null, "by_player": _by_player}


func restore(state: Dictionary) -> void:
	typed = null
	if state.get("sheet") != null:
		typed = Office80TypedSheet.new()
		typed.restore(state.sheet)
	_by_player = bool(state.get("by_player", false))
	_answer()
	_show_sheet()


# Typing

func type(letter: String) -> void:
	letter = SWAPS.get(letter, letter)
	if typed == null or not Office80TypedSheet.has_letter(letter):
		return
	if not typed.strike(letter):
		_locked()
		return
	_by_player = true
	_turn_ball(letter)
	_hit = 1.0
	sound("office80_strike", PLATEN, -9.0 if letter in ".,'`-" else -6.0, randf_range(0.93, 1.07))
	_redraw()
	_check_bell()


func space() -> void:
	if typed == null or typed.space():
		sound("office80_space", PLATEN, -13.0, randf_range(0.95, 1.05))
		_check_bell()
	else:
		_locked()


func carriage_return() -> void:
	if typed == null:
		sound("office80_return", PLATEN, -8.0)
		return
	sound("office80_return", PLATEN, -8.0, randf_range(0.97, 1.03))
	if not typed.new_line():
		_station.say_hint("The page is full.   [F3]  Take it out")
	elif _told_full:
		_station.say_hint(HINT)
	_told_full = false


func _check_bell() -> void:
	if typed != null and typed.column == Office80TypedSheet.BELL_AT:
		sound("office80_margin_bell", Vector3(0.15, 0.1, -0.05), -13.0)


func _locked() -> void:
	sound("office80_space", PLATEN, -8.0, 0.7)
	if not _told_full:
		_told_full = true
		_station.say_hint("End of the line.   [Enter]  Return")


func _key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code == KEY_SHIFT:
		if key.pressed:
			_keys.press("shift", true)
		else:
			_keys.let_go("shift")
		return
	if not key.pressed:
		return
	var id: String = CODES.get(code, OS.get_keycode_string(code).to_lower())
	# Only a few keys on these machines repeat.
	if key.echo and id not in ["space", "back", "-", "return", "x"] and code not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return
	_keys.press(id)
	match code:
		KEY_ENTER, KEY_KP_ENTER:
			carriage_return()
		KEY_BACKSPACE, KEY_LEFT:
			if typed != null and typed.back():
				sound("office80_space", PLATEN, -12.0, 1.15)
		KEY_SPACE, KEY_RIGHT:
			space()
		KEY_TAB:
			sound("office80_space", PLATEN, -8.0, 0.85)
			for i: int in 5 - (typed.column if typed != null else 0) % 5:
				if typed != null:
					typed.space()
		KEY_DELETE:
			_correct()
		KEY_UP, KEY_DOWN:
			if typed != null and typed.roll(1 if code == KEY_DOWN else -1):
				sound("office80_ratchet", PLATEN, -10.0)
		KEY_F2:
			_set_ribbon()
		KEY_F3:
			_swap_paper()
		KEY_CAPSLOCK:
			sound("click", PLATEN, -12.0, 0.8)
		_:
			if key.unicode > 32:
				type(String.chr(key.unicode))


func _correct() -> void:
	if typed == null:
		return
	var covered := typed.white_out()
	sound("office80_strike" if covered else "office80_space", PLATEN, -11.0, 0.88)
	if covered:
		_by_player = true
		_hit = 1.0
		_redraw()


func _set_ribbon() -> void:
	if typed != null:
		typed.red = not typed.red
		sound("click", Vector3(-0.18, 0.08, 0.1), -6.0, 0.9)
		_place_switch()


# Paper

func _paper_prompt() -> String:
	if typed != null:
		return "Take the page"
	var sheet := carried_sheet()
	if sheet.is_empty():
		return "Feed in a clean sheet"
	return "Feed the page back in" if Office80TypedSheet.can_feed(sheet) else "Feed in a clean sheet"


func _use_paper(player: Player) -> void:
	if typed == null:
		var sheet := carried_sheet()
		if Office80TypedSheet.can_feed(sheet):
			feed(Office80TypedSheet.from_sheet(sheet))
			Hands.of(player).discard()
		else:
			feed(Office80TypedSheet.new())
		return
	give_to(player, take_out())


func take_out() -> Dictionary:
	var sheet := typed.sheet()
	typed = null
	sound("office80_ratchet", PLATEN, -6.0)
	_show_sheet()
	return sheet


func feed(new_sheet: Office80TypedSheet) -> void:
	typed = new_sheet
	_by_player = not typed.is_blank()
	sound("office80_ratchet", PLATEN, -6.0, 0.9)
	sound("page", PLATEN, -14.0)
	_show_sheet()
	_shown_line = -4.0
	set_process(true)


## From the keyboard: out with this page and in with a clean one.
func _swap_paper() -> void:
	if typed == null:
		feed(Office80TypedSheet.new())
		_station.say_hint(HINT)
	elif typed.is_blank():
		_station.say_hint("The page is still blank.")
	else:
		Hands.of(_station.player).take(Office80Sheets.hold(take_out()))
		_station.say_hint("The page is in your hand.   [F3]  Feed in a clean sheet")


# Someone else

## Once in a whole game, a page the player added to has one more line.
func _answer() -> void:
	if typed == null or not _by_player or typed.strikes.size() < 12 or Facts.has(VISITED):
		return
	var at := typed.last_line() + 2
	if at >= Office80TypedSheet.LINES:
		return
	if _pages.is_empty():
		_pages = Building.read_json(PAGES)
	Facts.put(VISITED, true)
	typed.line = at
	typed.column = 0
	typed.red = false
	typed.write(String((_pages.answer as Array)[0]))
	_by_player = false


func _wait_for_empty_room() -> void:
	while is_inside_tree() and _left_at >= 0.0 and not Facts.has(VISITED):
		await pause(4.0)
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if _left_at < 0.0 or player == null:
			return
		var away := player.global_position - global_position
		if away.length() > 9.0 and Time.get_ticks_msec() / 1000.0 - _left_at > LATER:
			_answer()
			_show_sheet()
			return


# Looks

func _begin() -> void:
	_left_at = -1.0
	_motor.play()
	_light.mesh = Blocks.box_mesh(Vector3(0.008, 0.003, 0.012), "#d8641c g1")
	sound("click", Vector3(0.18, 0.08, 0.15), -8.0, 0.8)
	_told_full = false
	set_process(true)


func _stop() -> void:
	_keys.let_go()
	_motor.stop()
	_light.mesh = Blocks.box_mesh(Vector3(0.008, 0.003, 0.012), "#4a1208 r0.3")
	if is_inside_tree() and _by_player and not Facts.has(VISITED):
		_left_at = Time.get_ticks_msec() / 1000.0
		_wait_for_empty_room()


func _process(delta: float) -> void:
	var line := float(typed.line) if typed != null else 0.0
	_shown_line = move_toward(_shown_line, line, delta * maxf(10.0, absf(line - _shown_line) * 14.0))
	if typed != null and absf(_shown_line - _drawn_line) > 0.004:
		_platen.rotation.x -= (_shown_line - _drawn_line) * Office80TypedSheet.pitch() * DOT / PLATEN_RADIUS if _drawn_line > -50.0 else 0.0
		_bend_paper()
	if _station.in_use(): # Draw back as the page grows tall.
		var tall := smoothstep(7.0, 24.0, _shown_line)
		_station.field_of_view = lerpf(47.0, 57.0, tall)
		_station.view.transform = _view.rotated_local(Vector3.RIGHT, tall * 0.13)
	var column := typed.column if typed != null else 0
	var x := column_x(column)
	_carrier.position.x = move_toward(_carrier.position.x, x, delta * maxf(0.25, absf(x - _carrier.position.x) * 16.0))
	_hit = maxf(0.0, _hit - delta * 11.0)
	# The ball jumps to the paper and drops back.
	_ball_arm.position = REST * (1.0 - sin(minf(_hit, 1.0) * PI * 0.5))
	if not _station.in_use() and _hit == 0.0 and is_equal_approx(_shown_line, line) and is_equal_approx(_carrier.position.x, x):
		set_process(false)


static func column_x(column: int) -> float:
	return (Office80TypedSheet.LEFT + (column + 0.5) * Office80TypedSheet.ADVANCE) * DOT - SHEET.x / 2.0


func _turn_ball(letter: String) -> void:
	var place := maxi(BALL.find(letter), 0)
	var tween := create_tween().set_parallel()
	var turn := PI - TAU * (place % 22 + 0.5) / 22.0
	turn = _ball.rotation.y + wrapf(turn - _ball.rotation.y, -PI, PI)
	tween.tween_property(_ball, "rotation:y", turn, 0.05)
	tween.tween_property(_ball, "rotation:x", (place / 22 - 1.5) * 0.25, 0.05)


func _redraw() -> void:
	_page.queue_redraw()
	_drawing.render_target_update_mode = SubViewport.UPDATE_ONCE


func _show_sheet() -> void:
	_paper.visible = typed != null
	if typed != null:
		_page.typed = typed
		_shown_line = typed.line
		_carrier.position.x = column_x(typed.column)
		_redraw()
		_bend_paper()
	_place_switch()
	refresh()


func _place_switch() -> void:
	_switch.position.z = 0.111 if typed != null and typed.red else 0.127
	_switch.position.y = 0.0805 if typed != null and typed.red else 0.0748


## Lays the sheet round the platen for the line now being typed. `x` counts along
## the paper from where letters land, up being positive.
func _bend_paper() -> void:
	_drawn_line = _shown_line
	const STEP := 0.005
	var here := (DocumentPage.MARGIN + 13.0 + _shown_line * Office80TypedSheet.pitch()) * DOT
	var spots: Array[Array] = [] # Distance, place and which way is out.
	for way: float in [1.0, -1.0]:
		var far := here if way > 0 else SHEET.y - here
		var angle := STRIKE_ANGLE
		var at := PLATEN + Vector3(0, sin(angle), cos(angle)) * (PLATEN_RADIUS + 0.0006)
		var gone := 0.0
		var some: Array[Array] = []
		while true:
			some.append([gone * way, at, Vector3(0, sin(angle), cos(angle))])
			if gone >= far:
				break
			var step := minf(STEP, far - gone)
			gone += step
			var on_platen := angle < LEAVE_ANGLE if way > 0 else angle > -2.45
			# Free paper sags back a little under its own weight.
			angle += step * way * (1.0 / PLATEN_RADIUS if on_platen else (1.0 * gone / 0.28 if way > 0 else -0.6))
			at += Vector3(0, cos(angle), -sin(angle)) * step * way
		if way < 0:
			some.reverse()
			some.pop_back()
			spots = some + spots
		else:
			spots.append_array(some)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in spots.size():
		for side: float in [-1.0, 1.0]:
			points.append((spots[i][1] as Vector3) + Vector3(side * SHEET.x / 2.0, 0, 0))
			normals.append(spots[i][2])
			uvs.append(Vector2(0.5 + side * 0.5, (here - float(spots[i][0])) / SHEET.y))
		if i > 0:
			var a := i * 2
			indices.append_array(PackedInt32Array([a - 2, a, a - 1, a - 1, a, a + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := _paper.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _ink)


func _build_paper() -> void:
	_drawing = SubViewport.new()
	_drawing.size = DocumentPage.pixels({})
	_drawing.disable_3d = true
	_drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_drawing)
	_page = Office80TypedPage.new(Office80TypedSheet.new())
	_drawing.add_child(_page)
	_ink = Office80Sheets.material_of(_drawing.get_texture())
	_paper = part(ArrayMesh.new(), Vector3.ZERO)


func _build_carrier() -> void:
	_platen = pivot(PLATEN)
	var roller := cylinder(PLATEN_RADIUS, 0.396, Vector3.ZERO, "#1b1a19 r0.7", _platen)
	roller.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var outline: Array[Vector2] = [Vector2(0, -0.013), Vector2(0.013, -0.013), Vector2(0.0165, -0.009), Vector2(0.0165, 0.007), Vector2(0.014, 0.012), Vector2(0.006, 0.013), Vector2(0, 0.0125)]
		var knob := lathe(outline, Vector3(side * 0.244, 0, 0), "plastic_black", _platen)
		knob.rotation.z = -side * PI / 2.0
		for i: int in 10: # Grips, which show it turning.
			var turn := TAU * i / 10.0
			box(Vector3(0.015, 0.0025, 0.004), Vector3(side * 0.243, cos(turn) * 0.0165, sin(turn) * 0.0165), "#2a2522 r0.35", _platen).rotation.x = turn
	# The bail that holds the paper down, with its rollers.
	_bail = pivot(PLATEN + Vector3(0, 0.0262, 0.0135))
	tube([Vector3(-0.194, -0.026, -0.012), Vector3(-0.192, -0.004, 0), Vector3(-0.188, 0, 0.002), Vector3(0.188, 0, 0.002), Vector3(0.192, -0.004, 0), Vector3(0.194, -0.026, -0.012)], 0.0017, "chrome", _bail)
	for x: float in [-0.0985, 0.0985]:
		cylinder(0.0055, 0.014, Vector3(x, 0, 0.002), "#1b1a19 r0.7", _bail).rotation.z = PI / 2.0
	var land := PLATEN + Vector3(0, sin(STRIKE_ANGLE), cos(STRIKE_ANGLE)) * (PLATEN_RADIUS + 0.0148)
	_carrier = pivot(Vector3(column_x(0), 0, 0))
	rounded(Vector3(0.062, 0.018, 0.03), 0.004, Vector3(0, 0.103, -0.036), "#2a2522 r0.35", _carrier)
	# The ribbon cartridge hugs the ball.
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.012, 0.002), Vector2(0.012, 0.009), Vector2(0.0105, 0.011), Vector2(0.004, 0.011), Vector2(0.004, 0.009), Vector2(0, 0.009)],
				Vector3(side * 0.028, 0.112, -0.034), "#cfc4a8 r0.55", _carrier)
		box(Vector3(0.0015, 0.007, 0.022), Vector3(side * 0.0205, 0.119, -0.052), "#14100e r0.9", _carrier).rotation.y = side * 0.35
	box(Vector3(0.034, 0.006, 0.0012), Vector3(0, 0.122, -0.0635), "#14100e r0.9", _carrier).rotation.x = -STRIKE_ANGLE
	_ball_arm = pivot(REST, _carrier)
	var post := cylinder(0.003, 0.03, land + Vector3(0, -0.012, 0.005), "chrome", _ball_arm)
	post.rotation.x = 0.25
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/office80/type_ball.png") as Texture2D
	paint.metallic = 0.75
	paint.roughness = 0.32
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var globe := SphereMesh.new()
	globe.radius = 0.0145
	globe.height = 0.029
	globe.radial_segments = 24
	globe.rings = 12
	globe.material = paint
	var tilt := pivot(land, _ball_arm)
	tilt.rotation.x = 0.35
	_ball = part(globe, Vector3.ZERO, tilt)
	cylinder(0.0065, 0.004, Vector3(0, 0.0142, 0), "#1b1a19 r0.7", tilt)
	box(Vector3(0.018, 0.0022, 0.0035), Vector3(0, 0.017, 0), "chrome", tilt)


func _build_keys() -> void:
	_keys = Office80Keys.new()
	add_child(_keys)
	var pale := Color("d9cfb4")
	var dark := Color("6b5d49")
	for row: int in ROWS.size():
		var wide := 0.0
		for key: String in ROWS[row]:
			wide += float(key.get_slice(":", 1)) if key.length() > 1 and ":" in key.substr(1) else 1.0
		var x := -wide / 2.0
		for key: String in ROWS[row]:
			var units := float(key.get_slice(":", 1)) if key.length() > 1 and ":" in key.substr(1) else 1.0
			var id := key.get_slice(":", 0) if key.length() > 1 else key
			var z := 0.0805 + row * UNIT * 1.03
			var plain := id.length() == 1
			_keys.add_key(id, Vector3((x + units / 2.0) * UNIT, _slope(z) + 0.0015, z), Vector3(UNIT * (units - 0.06), 0.0115, UNIT * 0.94),
					Color("b5562a") if id == "correct" else (pale if plain or id == "space" else dark), UNIT, 0.16)
			x += units
	_keys.build()
	_switch = pivot(Vector3(-0.175, 0.0748, 0.127))
	rounded(Vector3(0.011, 0.007, 0.008), 0.0025, Vector3.ZERO, "#ece6d4 r0.5", _switch)
	box(Vector3(0.005, 0.0012, 0.03), Vector3(-0.175, 0.0745, 0.119), "#161412 r0.85").rotation.x = 0.35
	for red: int in 2:
		var spot := box(Vector3(0.004, 0.0012, 0.004), Vector3(-0.1865, [0.0725, 0.0787][red], [0.127, 0.111][red]), ["#161412 r0.6", "#b03020 r0.6"][red])
		spot.rotation.x = 0.35


## The height of the deck under the keys.
static func _slope(z: float) -> float:
	return 0.0465 + (0.186 - z) * 0.3617
