extends Prop
## Blip, a kiosk that sells cell phones. The demo phone has messages, a game and
## ringtones, and wears whichever faceplate was snapped on last.

enum Mode { IDLE, MENU, MESSAGES, MESSAGE, TUNES, GAME, OVER }

const DOTS := Vector2i(96, 64)
const INK := Color("1d2f16")
const PAPER := Color("a9d24a")
const ROW := 10
const MENU: Array[String] = ["MESSAGES", "GAME: TRAIL", "RINGTONES"]
## Who from, and the words, at most 15 letters a line and 5 lines.
const MESSAGES: Array[Array] = [
	["DANI", "R U STILL IN\nTHE BLDG?\nEVERY1 LEFT\nAT 5. LOL"],
	["WORK", "PLS DONT USE\nTHE STAIRS\n2NITE. THX"],
	["UNKNOWN", "NICE COAT.\nJK CANT C IT\nFROM HERE.\nTTYL"],
	["ME", "IF THIS RINGS\nDONT PICK UP.\nITS U.\nG2G"],
]
const TUNES: Array[Array] = [
	["ODE TO JOY", "ode"], ["FUR ELISE", "elise"], ["MTN KING", "king"], ["TOCCATA", "toccata"], ["NOBODY HOME", "nobody"],
]
## Name, color and what you think of it.
const PLATES: Array[Array] = [
	["aqua", "18b4c4", "The color of a pool with nobody in it."],
	["tangerine", "ff7a18", "It looks faster already."],
	["grape", "7440c8", "Very grown-up."],
	["lime", "90d418", "You could find this one in the dark."],
	["bubble gum", "ff6cb0", "It smells like it, too."],
	["silver", "c2cad4", "It matches the elevator."],
]
const HINT := "[W] [S]  Choose      [Enter]  Select      [Backspace]  Back      [Esc]  Leave"
const GAME_HINT := "[W] [A] [S] [D]  Turn      [Backspace]  Back      [Esc]  Leave"
const PHONE := Vector3(0, 1.29, 0.27)
const SPEAKER := Vector3(0, 1.5, 0.3)

## The game's field, in cells of four dots.
const FIELD := Vector2i(23, 12)
const CELL := 4
const FIELD_AT := Vector2i(2, 13)
const SLOWEST := 0.17
const FASTEST := 0.075

var mode := Mode.IDLE
var chosen := 0
var plate := 0
var best := 0
var score := 0
var trail: Array[Vector2i] = [] # Head first.
var heading := Vector2i.RIGHT
var crumb := Vector2i.ZERO

var _turns: Array[Vector2i] = []
var _until := 0.0
var _picture := Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_RGB8)
var _texture: ImageTexture
var _glass: StandardMaterial3D
var _front: MeshInstance3D
var _plates: Array[MeshInstance3D] = []
var _station: PropStation
var _ringer: AudioStreamPlayer3D


func _ready() -> void:
	set_process(false)
	remember()
	_make_plates()
	_make_screen()
	words("blip", 0.31, Vector3(0, 2.095, 0.085), Color("ffffff"), "round")
	words("blip", 0.042, PHONE + Vector3(0, 0.247, 0.0165), Color("ffffff"), "round")
	words("talk is cheap", 0.085, Vector3(0, 0.72, 0.374), Color("0e8f9e"), "round")
	var digits := words("1     2     3\n4     5     6\n7     8     9\n*     0     #", 0.026, Vector3(0, 1.186, 0.2985), Color("20506a"), "terminal")
	digits.line_spacing = 0.05 / digits.pixel_size - digits.font.get_height(digits.font_size)
	digits.visibility_range_end = 6.0
	_station = station("Try the demo phone", HINT, Vector3(0.3, 0.68, 0.16), Vector3(0, 1.3, 0.24), Vector3(0, 1.385, 0.86), Vector3(0, 1.375, 0.28))
	_station.field_of_view = 42.0
	_station.pressed.connect(_on_key)
	_station.began.connect(_open.bind(Mode.MENU))
	_station.finished.connect(_open.bind(Mode.IDLE))
	_wear(plate)
	_open(Mode.IDLE)


func capture() -> Variant:
	return {"plate": plate, "best": best}


func restore(state: Variant) -> void:
	best = int(state.best)
	_wear(clampi(int(state.plate), 0, PLATES.size() - 1))


func _process(delta: float) -> void:
	_until -= delta
	if _until <= 0.0:
		_until = maxf(SLOWEST - score * 0.004, FASTEST)
		step()


## Moves the trail one cell on.
func step() -> void:
	if mode != Mode.GAME:
		return
	if not _turns.is_empty():
		heading = _turns.pop_front()
	var next := trail[0] + heading
	var eats := next == crumb
	var in_the_way := trail if eats else trail.slice(0, -1) # The tail moves out of the way.
	if not Rect2i(Vector2i.ZERO, FIELD).has_point(next) or next in in_the_way:
		sound("mall_phone_lost", SPEAKER, -12.0)
		_open(Mode.OVER)
		return
	trail.push_front(next)
	if eats:
		score += 1
		best = maxi(best, score)
		sound("mall_phone_crumb", SPEAKER, -14.0)
		_drop_crumb()
	else:
		trail.pop_back()
	_paint()


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed(&"forward", true):
		_push(Vector2i.UP)
	elif event.is_action_pressed(&"back", true):
		_push(Vector2i.DOWN)
	elif event.is_action_pressed(&"left"):
		_push(Vector2i.LEFT)
	elif event.is_action_pressed(&"right"):
		_push(Vector2i.RIGHT)
	elif event.is_action_pressed(&"fire"):
		_select()
	elif key != null and key.pressed and not key.echo and key.physical_keycode == KEY_BACKSPACE:
		_back()


func _push(way: Vector2i) -> void:
	if mode == Mode.GAME:
		var last: Vector2i = heading if _turns.is_empty() else _turns[-1]
		if _turns.size() < 2 and way != last and way != -last:
			_turns.append(way)
		return
	var many := _rows().size()
	if way.y == 0 or many == 0:
		return
	chosen = posmod(chosen + way.y, many)
	_click()
	_hush()
	_paint()


func _select() -> void:
	match mode:
		Mode.MENU:
			_click()
			_open([Mode.MESSAGES, Mode.GAME, Mode.TUNES][chosen])
		Mode.MESSAGES:
			_click()
			_open(Mode.MESSAGE, chosen)
		Mode.MESSAGE:
			_back()
		Mode.TUNES:
			_ring(chosen)
		Mode.OVER:
			_click()
			_open(Mode.GAME)


func _back() -> void:
	_click()
	match mode:
		Mode.MENU:
			_station.leave()
		Mode.MESSAGE:
			_open(Mode.MESSAGES, chosen)
		Mode.MESSAGES:
			_open(Mode.MENU, 0)
		Mode.GAME, Mode.OVER:
			_open(Mode.MENU, 1)
		Mode.TUNES:
			_open(Mode.MENU, 2)


func _open(what: Mode, row := 0) -> void:
	_hush()
	mode = what
	chosen = row
	set_process(mode == Mode.GAME)
	if mode == Mode.GAME:
		_start()
	if _station.in_use():
		_station.say_hint(GAME_HINT if mode == Mode.GAME else HINT)
	_glass.albedo_color = Color.WHITE * (0.55 if mode == Mode.IDLE else 0.95)
	_paint()


func _start() -> void:
	score = 0
	heading = Vector2i.RIGHT
	_turns.clear()
	trail.assign([Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6), Vector2i(3, 6)])
	_until = 0.6
	_drop_crumb()


func _drop_crumb() -> void:
	var free: Array[Vector2i] = []
	for y: int in FIELD.y:
		for x: int in FIELD.x:
			if not Vector2i(x, y) in trail:
				free.append(Vector2i(x, y))
	if not free.is_empty():
		crumb = free.pick_random()


func _ring(which: int) -> void:
	if _ringer == null:
		_ringer = loop("mall_phone_tune_" + String(TUNES[which][1]), SPEAKER, -9.0)
		_ringer.finished.connect(_paint)
	if _ringer.playing:
		_ringer.stop()
	else:
		_ringer.stream = Sounds.stream("mall_phone_tune_" + String(TUNES[which][1]))
		_ringer.play()
	_paint()


func is_ringing() -> bool:
	return _ringer != null and _ringer.playing


func _hush() -> void:
	if _ringer != null:
		_ringer.stop()


func _click() -> void:
	sound("mall_phone_key", SPEAKER, -18.0)


# --- The screen ---

func _rows() -> Array[String]:
	var result: Array[String] = []
	match mode:
		Mode.MENU:
			result = MENU
		Mode.MESSAGES:
			for message: Array in MESSAGES:
				result.append(message[0])
		Mode.TUNES:
			for tune: Array in TUNES:
				result.append(tune[0])
	return result


func _paint() -> void:
	_picture.fill(PAPER)
	match mode:
		Mode.IDLE:
			PixelFont.stamp(_picture, "BLIP", Vector2i(25, 12), INK, 2)
			_center("NO SERVICE", 34)
			_center("TRY ME", 48)
		Mode.MENU:
			_title("BLIP")
			_list()
		Mode.MESSAGES:
			_title("MESSAGES")
			_list()
		Mode.TUNES:
			_title("RINGTONES")
			_list()
		Mode.MESSAGE:
			_title("FROM " + String(MESSAGES[chosen][0]))
			var lines := String(MESSAGES[chosen][1]).split("\n")
			for i: int in lines.size():
				PixelFont.stamp(_picture, lines[i], Vector2i(3, 13 + i * ROW), INK)
		Mode.GAME:
			_title("TRAIL  %d" % score)
			_picture.fill_rect(Rect2i(0, 11, DOTS.x, DOTS.y - 11), INK)
			_picture.fill_rect(Rect2i(FIELD_AT - Vector2i.ONE, FIELD * CELL + Vector2i.ONE), PAPER)
			for cell: Vector2i in trail:
				_picture.fill_rect(Rect2i(FIELD_AT + cell * CELL, Vector2i.ONE * (CELL - 1)), INK)
			var at := FIELD_AT + crumb * CELL
			_picture.fill_rect(Rect2i(at + Vector2i(1, 0), Vector2i(1, 3)), INK)
			_picture.fill_rect(Rect2i(at + Vector2i(0, 1), Vector2i(3, 1)), INK)
		Mode.OVER:
			_title("TRAIL LOST")
			_center("SCORE %d" % score, 17)
			_center("BEST %d" % best, 29)
			_center("ENTER: AGAIN", 48)
	if _texture == null:
		_texture = ImageTexture.create_from_image(_picture)
	else:
		_texture.update(_picture)


func _title(text: String) -> void:
	_picture.fill_rect(Rect2i(0, 0, DOTS.x, 10), INK)
	PixelFont.stamp(_picture, text, Vector2i(3, 1), PAPER)


func _list() -> void:
	var rows := _rows()
	for i: int in rows.size():
		var y := 12 + i * ROW
		if i == chosen:
			_picture.fill_rect(Rect2i(1, y, DOTS.x - 2, ROW), INK)
			if is_ringing(): # Bars, while it plays.
				for bar: int in 3:
					_picture.fill_rect(Rect2i(84 + bar * 3, y + 6 - bar * 2, 2, 3 + bar * 2), PAPER)
		PixelFont.stamp(_picture, rows[i], Vector2i(4, y + 1), PAPER if i == chosen else INK)


func _center(text: String, y: int) -> void:
	PixelFont.stamp(_picture, text, Vector2i(roundi((DOTS.x - PixelFont.width(text)) / 2.0), y), INK)


func _make_screen() -> void:
	_paint()
	_glass = StandardMaterial3D.new()
	_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_glass.albedo_texture = _texture
	var pane := QuadMesh.new()
	pane.size = Vector2(0.174, 0.116)
	pane.material = _glass
	part(pane, Vector3(0, 1.43, 0.2945))


# --- Faceplates ---

func _make_plates() -> void:
	var outline := PackedVector2Array()
	for i: int in 40: # A box with fat sides.
		var turn := TAU * i / 40.0
		var way := Vector2(cos(turn), sin(turn))
		outline.append(Vector2(signf(way.x) * pow(absf(way.x), 0.42) * 0.13, signf(way.y) * pow(absf(way.y), 0.42) * 0.29))
	var shell := Shapes.prism(outline, 0.03, null)
	_front = part(shell, PHONE)
	for i: int in PLATES.size():
		var at := Vector3((-0.53 + i * 0.14) if i < 3 else (0.25 + (i - 3) * 0.14), 1.36, 0.05)
		var made := part(shell, at)
		made.scale = Vector3.ONE * 0.46
		made.material_override = _color(i)
		box(Vector3(0.18, 0.12, 0.004), Vector3(0, 0.14, 0.0155), "#20303a r0.3", made)
		_plates.append(made)
		handle("Snap on the %s faceplate" % PLATES[i][0], Vector3(0.135, 0.3, 0.08), at, _on_plate.bind(i))


func _on_plate(_player: Player, which: int) -> void:
	if which == plate:
		Captions.say(self, "The phone is wearing that one.")
		return
	_wear(which)
	sound("mall_phone_snap", PHONE, -8.0)
	Captions.say(self, PLATES[which][2])
	fact("mall.phone_plate")


func _wear(which: int) -> void:
	plate = which
	_front.material_override = _color(which)
	for i: int in _plates.size():
		_plates[i].visible = i != which


func _color(which: int) -> Material:
	return Blocks.material("#%s r0.15 g0.12" % PLATES[which][1])
