class_name ManagerTypewriter
extends Prop
## A typewriter that works. The sheet in it stays as it was left, and can be
## taken out.

const WIDE := 34
const LINES := 23
const PAPER := Vector2(0.216, 0.28)
const CELL := Vector2(0.0054, 0.0108) # Of one letter.
const EDGE := Vector2(0.0162, 0.024) # The margins.
const DETAIL := 4000.0 # Dots to a meter.
const STRIKE := Vector3(0, 0.147, -0.082) # Where the type meets the paper.
const ROWS: Array[String] = ["1234567890-", "QWERTYUIOP'", "ASDFGHJKL;:", "ZXCVBNM,.?!"]
const KEY := 0.0235
const LEFT_IN_IT := "Tonight's house:  1\n\n"

## What is on the sheet, one line for each line typed.
var text := LEFT_IN_IT

var _station: PropStation
var _sheet: ManagerSheet
var _paper: MeshInstance3D
var _paint: StandardMaterial3D
var _carriage: Node3D
var _bar: Node3D
var _keys: MultiMesh
var _homes: Array[Transform3D] = []
var _press := PackedFloat32Array()
var _slide: Tween


func _ready() -> void:
	remember()
	_build_keys()
	_carriage = pivot(Vector3.ZERO)
	var roller := pivot(Vector3(0, STRIKE.y, STRIKE.z - 0.021), _carriage)
	cylinder(0.02, 0.27, Vector3.ZERO, "#141213 r0.7", roller).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		cylinder(0.013, 0.05, Vector3(side * 0.158, 0, 0), "#0c0b0c r0.22", roller).rotation.z = PI / 2.0
		cylinder(0.0145, 0.004, Vector3(side * 0.137, 0, 0), "brass", roller).rotation.z = PI / 2.0
		box(Vector3(0.006, 0.05, 0.06), Vector3(side * 0.138, -0.012, -0.012), "metal", roller)
	box(Vector3(0.27, 0.006, 0.05), Vector3(0, -0.034, -0.012), "metal", roller)
	tube([Vector3(-0.1, 0.021, 0.008), Vector3(0.1, 0.021, 0.008)], 0.0025, "chrome", roller) # The paper bail.
	tube([Vector3(-0.14, 0.005, 0.0), Vector3(-0.17, 0.02, 0.04), Vector3(-0.185, 0.022, 0.075)], 0.003, "chrome", roller) # The return lever.
	ManagerParts.merge(roller)
	_sheet = ManagerSheet.new(Vector2i(PAPER * DETAIL), _draw_page)
	add_child(_sheet)
	_paint = _sheet.material(0.9, 0.1)
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(PAPER.x, 1.0)
	quad.center_offset = Vector3(0, 0.5, 0)
	quad.material = _paint
	_paper = part(quad, STRIKE, _carriage)
	_paper.rotation.x = deg_to_rad(-17)
	_bar = pivot(Vector3(0, 0.112, -0.01))
	box(Vector3(0.003, 0.003, 0.075), Vector3(0, 0, -0.0375), "metal", _bar)
	box(Vector3(0.006, 0.01, 0.006), Vector3(0, 0.003, -0.074), "metal", _bar)
	ManagerParts.merge(_bar)
	_bar.hide()
	var maker := words("SOLILOQUY  No. 9", 0.012, Vector3(0, 0.1206, -0.028), Color(0.86, 0.66, 0.34), "deco")
	maker.rotation.x = -PI / 2.0
	maker.visibility_range_end = 4.0
	_station = station("Type something", "Type      [Enter]  New line      [Tab]  Take out the page", Vector3(0.38, 0.22, 0.4), Vector3(0, 0.11, 0),
			Vector3(0, 0.49, 0.29), Vector3(0, 0.13, -0.005))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_place()
	Blocks.light_from_probes(self)


func _build_keys() -> void:
	var cap := pivot(Vector3.ZERO)
	cylinder(0.0092, 0.004, Vector3.ZERO, "brass", cap)
	cylinder(0.0078, 0.0048, Vector3.ZERO, "#171415 r0.3", cap)
	box(Vector3(0.003, 0.03, 0.003), Vector3(0, -0.017, 0), "metal", cap)
	var mesh := ManagerParts.merged(cap)
	cap.free()
	for row: int in ROWS.size():
		for i: int in ROWS[row].length():
			_homes.append(Transform3D(Basis(Vector3.RIGHT, 0.2), _key_at(row, i)))
	_press.resize(_homes.size())
	_keys = ManagerParts.many(mesh, _homes, self)
	box(Vector3(0.15, 0.006, 0.013), Vector3(0, 0.052, 0.172), "#171415 r0.3")
	# The letters are one drawing, cut into a strip for each row of keys.
	const DOTS := 64
	var sheet := ManagerSheet.new(Vector2i(DOTS * 11, DOTS * ROWS.size()), func(on: Control) -> void:
		for row: int in ROWS.size():
			for i: int in ROWS[row].length():
				ManagerSheet.text(on, ROWS[row][i], Vector2((i + 0.5) * DOTS, row * DOTS + 44), "typed", 36, Color(0.95, 0.9, 0.78), HORIZONTAL_ALIGNMENT_CENTER, DOTS))
	sheet.transparent_bg = true
	add_child(sheet)
	for row: int in ROWS.size():
		var paint := sheet.material(0.5, 0.2)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.uv1_scale = Vector3(1, 1.0 / ROWS.size(), 1)
		paint.uv1_offset = Vector3(0, float(row) / ROWS.size(), 0)
		var strip := QuadMesh.new()
		strip.size = Vector2(11, 1) * KEY
		strip.material = paint
		var shown := part(strip, _key_at(row, 5) + Vector3(0, 0.0036, 0.0007))
		shown.rotation.x = -PI / 2.0 + 0.2
		shown.visibility_range_end = 3.0


static func _key_at(row: int, i: int) -> Vector3:
	return Vector3((i - 5) * KEY + [-0.006, 0.0, 0.005, 0.011][row], 0.1 - row * 0.0125, 0.068 + row * 0.0255)


func column() -> int:
	return text.length() - text.rfind("\n") - 1


func line() -> int:
	return text.count("\n")


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			type("\n")
		KEY_BACKSPACE:
			erase()
		KEY_TAB:
			if not key.echo:
				take_out(_station.player)
		_:
			if key.unicode >= 32 and key.unicode < 127:
				type(String.chr(key.unicode))


## Strikes one letter. False if the sheet is full.
func type(letter: String) -> bool:
	if letter == "\n" or column() >= WIDE:
		if line() >= LINES - 1:
			_station.say_hint("The page is full      [Tab]  Take it out")
			sound("switch", STRIKE, -14.0, 1.4)
			return false
		text += "\n"
		sound("foley_ratchet", STRIKE, -20.0, 2.2)
		_place(0.28)
		if letter == "\n":
			_sheet.redraw()
			return true
	text += letter
	_strike(letter)
	if column() == WIDE - 6:
		sound("order_bell", STRIKE, -18.0, 1.7)
	_place(0.05)
	_sheet.redraw()
	return true


func erase() -> void:
	if text.is_empty():
		return
	text = text.left(-1)
	sound("switch", STRIKE, -18.0, 1.8)
	_place(0.05)
	_sheet.redraw()


func _strike(letter: String) -> void:
	if letter == " ":
		sound("click", STRIKE, -12.0, 0.7)
		return
	sound("tile", STRIKE, -9.0, randf_range(1.25, 1.45))
	var place := 0
	for row: String in ROWS:
		var i := row.find(letter.to_upper())
		if i >= 0:
			_press[place + i] = 1.0
			_bar.position.x = (i - 5) * 0.008
			_bar.rotation.y = (i - 5) * 0.11
		place += row.length()
	_bar.show()
	_bar.rotation.x = 0.1
	var swing := create_tween()
	swing.tween_property(_bar, "rotation:x", 0.44, 0.03)
	swing.tween_property(_bar, "rotation:x", 0.0, 0.07)
	swing.tween_callback(_bar.hide)


## Moves the carriage and the paper to where the next letter goes.
func _place(seconds := 0.0) -> void:
	var to := PAPER.x / 2.0 - EDGE.x - (mini(column(), WIDE - 1) + 0.5) * CELL.x
	var high := EDGE.y + (line() + 1) * CELL.y
	if _slide != null:
		_slide.kill()
	if seconds == 0.0:
		_carriage.position.x = to
		_roll(high)
		return
	_slide = create_tween().set_parallel()
	_slide.tween_property(_carriage, "position:x", to, seconds)
	_slide.tween_method(_roll, _paper.scale.y, high, seconds)


## Shows this much of the sheet above the roller.
func _roll(high: float) -> void:
	_paper.scale.y = high
	_paint.uv1_scale.y = high / PAPER.y


func _process(delta: float) -> void:
	for i: int in _press.size():
		if _press[i] > 0.0:
			_press[i] = maxf(_press[i] - delta * 8.0, 0.0)
			_keys.set_instance_transform(i, _homes[i].translated(Vector3(0, -0.008 * _press[i], 0)))


func _draw_page(on: Control) -> void:
	draw_text(on, text)


static func draw_text(on: Control, said: String) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.93, 0.9, 0.82))
	var font := Lettering.font("typed")
	var points := int(CELL.x * DETAIL * 64.0 / font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	var lines := said.split("\n")
	for row: int in lines.size():
		for i: int in lines[row].length():
			var wear := hash(i * 31 + row * 977) # No two letters land quite alike.
			var at := (EDGE + Vector2(i, row + 0.78) * CELL) * DETAIL + Vector2(0, wear % 5 - 2) * 0.6
			on.draw_char(font, at, lines[row][i], points, Color(0.1, 0.09, 0.12, 0.8 + (wear / 7) % 5 * 0.05))


func take_out(player: Player) -> void:
	if text.strip_edges().is_empty():
		_station.say_hint("The page is blank")
		return
	var sheet := page(text)
	sound("foley_ratchet", STRIKE, -14.0, 1.7)
	text = ""
	_place(0.3)
	_sheet.redraw()
	_station.leave()
	Hands.of(player).take(sheet)


## A typed page to carry around.
static func page(said: String) -> Held:
	var item := Held.new(&"typed_page", "Typed page", Vector3(0.2, 0.01, 0.26))
	var sheet := ManagerSheet.new(Vector2i(PAPER * DETAIL), draw_text.bind(said))
	item.add_child(sheet)
	var paint := sheet.material(0.9, 0.12)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = PAPER
	quad.material = paint
	Blocks.add_mesh(item, "Page", quad, Vector3(0, 0.003, 0)).rotation.x = -PI / 2.0
	item.data = {"text": said}
	item.mass = 0.02
	ManagerParts.closer(item, Transform3D(Basis.from_euler(Vector3(deg_to_rad(62), deg_to_rad(-12), 0)), Vector3(0.18, -0.2, -0.42)),
			Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, 0, -0.24)))
	return item


func capture() -> String:
	return text


func restore(state: String) -> void:
	text = state
	_place()
	_sheet.redraw()
