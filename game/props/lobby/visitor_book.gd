extends Prop
## The front desk's visitor book. Type a name and press Enter to sign. Somebody
## fills in the last column after the visitor has gone.

const SPREAD := Vector2(0.44, 0.29)
const PIXELS := Vector2i(1320, 870)
const ROWS := 9
const LONGEST := 20

## The player's own lines: [date, name].
var signed: Array = []
var typing := ""

var _station: PropStation
var _sheet: SubViewport
var _paper: Paper
var _pen: Node3D
var _seen := 0 # Lines somebody has answered.
var _at := 0


## Both pages, drawn when something changes.
class Paper extends Control:
	var lines: Array = []
	var first := 0
	var typing := ""
	var writing := false

	func _draw() -> void:
		var print_font := Lettering.font("serif")
		var hand := Lettering.font("hand")
		draw_rect(Rect2(Vector2.ZERO, size), Color("ece4cf"))
		var half := size.x / 2.0
		for shade: int in 12: # The fold.
			draw_rect(Rect2(half - 24 + shade * 4, 0, 4, size.y), Color(0.2, 0.14, 0.08, 0.16 - absf(shade - 5.5) * 0.026))
		for page: int in 2:
			var left := page * half + 44.0
			var wide := half - 88.0
			draw_string(Lettering.font("serif_bold"), Vector2(left, 72), "Visitors" if page == 0 else "Skyrise, New York", HORIZONTAL_ALIGNMENT_LEFT, wide, 40, Color("15402f"))
			for column: Array in [["DATE", 0.0], ["NAME", 0.25], ["HERE TO SEE", 0.68]]:
				draw_string(print_font, Vector2(left + wide * column[1], 116), column[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("6a6252"))
			for row: int in ROWS:
				var y := 192.0 + row * 72.0
				draw_line(Vector2(left, y + 12), Vector2(left + wide, y + 12), Color(0.35, 0.3, 0.2, 0.4), 1.5)
				var index := first + page * ROWS + row
				var ink := Color("25356b")
				if index < lines.size():
					var line: Array = lines[index]
					if line.size() > 3:
						ink = Color(String(line[3]))
					_write(hand, String(line[0]), Vector2(left, y), wide * 0.24, 27, ink)
					_write(hand, String(line[1]), Vector2(left + wide * 0.25, y), wide * 0.42, 40, ink)
					_write(hand, String(line[2]), Vector2(left + wide * 0.68, y), wide * 0.32, 32, ink)
				elif index == lines.size() and writing:
					_write(hand, typing + "_", Vector2(left + wide * 0.25, y), wide * 0.42, 40, ink)

	func _write(font: Font, text: String, at: Vector2, room: float, points: int, ink: Color) -> void:
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		if wide > room:
			points = int(points * room / wide)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


func _ready() -> void:
	remember()
	rounded(Vector3(SPREAD.x + 0.02, 0.008, SPREAD.y + 0.014), 0.003, Vector3(0, 0.004, 0), Lobby.COGNAC)
	rounded(Vector3(SPREAD.x + 0.002, 0.012, SPREAD.y), 0.003, Vector3(0, 0.013, 0), "#e2d8c0 r0.9")
	box(Vector3(0.008, 0.001, 0.06), Vector3(0.012, 0.0085, SPREAD.y / 2.0 + 0.02), Lobby.GREEN)
	Lobby.merge(self)
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	_paper = Paper.new()
	_paper.size = Vector2(PIXELS)
	_sheet.add_child(_paper)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _sheet.get_texture()
	material.emission_enabled = true # Keeps the writing readable.
	material.emission_texture = _sheet.get_texture()
	material.emission_energy_multiplier = 0.1
	material.roughness = 0.8
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = SPREAD
	quad.material = material
	part(quad, Vector3(0, 0.0195, 0)).rotation.x = -PI / 2.0
	_pen = pivot(Vector3(0.26, 0.006, 0.02))
	_pen.rotation.y = 0.2
	cylinder(0.0045, 0.12, Vector3.ZERO, Lobby.BLACK, _pen).rotation.x = PI / 2.0
	cylinder(0.0048, 0.02, Vector3(0, 0, -0.012), Lobby.BRASS, _pen).rotation.x = PI / 2.0
	_station = station("Sign the visitor book", "Type your name      [Enter]  Sign      [←] [→]  Pages      [Esc]  Step away",
			Vector3(SPREAD.x + 0.02, 0.05, SPREAD.y + 0.02), Vector3(0, 0.025, 0), Vector3(0, 0.36, 0.17), Vector3(0, 0.02, 0.0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_at = _last_spread()
		_show())
	_station.finished.connect(func() -> void:
		typing = ""
		if is_inside_tree():
			_show())
	_at = _last_spread()
	_show()


func capture() -> Variant:
	return {"signed": signed}


func restore(state: Variant) -> void:
	signed = (state as Dictionary).get("signed", [])
	_seen = signed.size()
	_at = _last_spread()
	_show()


## Every line in the book: [date, name, here to see, ink].
func lines() -> Array:
	var all: Array = Lobby.data().visitors.duplicate()
	for i: int in signed.size():
		all.append([signed[i][0], signed[i][1], Lobby.data().visitor_reply if i < _seen else ""])
	return all


func sign_name(name_written: String) -> void:
	var clean := name_written.strip_edges()
	if clean.is_empty():
		return
	signed.append([Lobby.today().capitalize(), clean])
	Facts.put("lobby.signed_as", clean)
	sound("pen_scratch", Vector3(0, 0.02, 0), -8.0, randf_range(0.95, 1.05))
	typing = ""
	_at = _last_spread()
	_show()


func _last_spread() -> int:
	return lines().size() / (ROWS * 2)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT:
		var next := clampi(_at + (1 if key.keycode == KEY_RIGHT else -1), 0, _last_spread())
		if next != _at:
			_at = next
			sound("page", Vector3.ZERO, -8.0)
			_show()
	elif key.keycode == KEY_BACKSPACE:
		typing = typing.left(-1)
		_show()
	elif key.echo:
		return
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		sign_name(typing)
	elif key.unicode >= 32 and key.unicode != 127 and typing.length() < LONGEST:
		typing += String.chr(key.unicode)
		_at = _last_spread()
		_show()


func _show() -> void:
	_paper.lines = lines()
	_paper.first = _at * ROWS * 2
	_paper.typing = typing
	_paper.writing = _station.in_use()
	_paper.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
