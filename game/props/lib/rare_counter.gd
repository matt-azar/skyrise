extends LibRareBench
## A frame for counting letters. The long card in it shows how often each letter
## of the cipher manuscript comes. Cards for four languages slide over it. None
## of them has ever fitted.

const ROWS := 12
const STEP := 0.0225
const LONG := 0.0072 ## Of a bar, in meters for each one in a hundred.
const NAMES: Array[String] = ["Latin", "English", "Italian", "German"]
const VERDICTS: Dictionary[String, String] = {
	"Latin": "Latin. Close, for the first three letters. Latin is always close.",
	"English": "English. It has too many letters that work hard. This has a few that do everything.",
	"Italian": "Italian. All four vowels at the top, as in a song. The cipher has nothing to sing.",
	"German": "German leans on its e. The cipher leans on its o, and its words end alike, like people leaving.",
}

var card := 0
var out := 1.0 ## How far the card is drawn aside, from 0 to 1.
var tried: Dictionary[String, bool] = {}

var _slide: Node3D
var _cards: Array[Node3D] = []
var _goal := 1.0


func _ready() -> void:
	remember()
	surface = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(20)), Vector3(0, 0.07, 0))
	reach = Vector2(0.2, 0.15)
	set_up("Count the letters", "[A] [D]  Change the card     [W] [S]  Slide it over", Vector3(0.4, 0.16, 0.34), Vector3(0, 0.08, 0), over(Vector2(0.03, 0.01), 0.5), over(Vector2(0.03, 0)), 42.0)
	station_.wants_mouse = false
	var found: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/grand_library/rare_counts.json"))
	var frame := pivot(Vector3.ZERO)
	frame.transform = surface
	_bars(frame, found.counts["The cipher"], "#2f2a22 r0.8", found.glyphs, "The cipher")
	_slide = pivot(Vector3.ZERO, frame)
	for name_: String in NAMES:
		var node := pivot(Vector3(0, 0.004, 0), _slide)
		_bars(node, found.counts[name_], "#a0402c r0.8", [], name_)
		_cards.append(node)
	_show()


func capture() -> Dictionary:
	return {"card": card, "out": _goal, "tried": tried.keys()}


func restore(state: Dictionary) -> void:
	card = clampi(int(state.get("card", 0)), 0, NAMES.size() - 1)
	_goal = float(state.get("out", 1.0))
	out = _goal
	for name_: Variant in state.get("tried", []):
		tried[String(name_)] = true
	_show()


## Twelve rows of a letter and a bar. The bars of a language are narrow, so both can be seen.
func _bars(under: Node3D, rows: Array, ink: String, glyphs: Array, title: String) -> void:
	var cipher := not glyphs.is_empty()
	var pieces: Array[Array] = []
	if cipher:
		pieces.append([Ironwork.box(Vector3(0.23, 0.002, 0.32), 0.0, "#ddd1b0 r0.95"), Vector3(0.02, 0.0, 0)])
	else: # A strip of clear horn with a wooden end to pull
		pieces.append([Ironwork.box(Vector3(0.03, 0.004, 0.3), 0.001, "#8a6238 r0.5"), Vector3(0.155, 0, 0)])
		pieces.append([Ironwork.box(Vector3(0.225, 0.001, 0.29), 0.0, "#f0e2b8 r0.2 a0.28"), Vector3(0.03, -0.001, 0)])
	for i: int in ROWS:
		var wide := float(rows[i][1]) * LONG
		pieces.append([Ironwork.box(Vector3(wide, 0.0012, 0.013 if cipher else 0.005), 0.0, ink), Vector3(-0.05 + wide / 2.0, 0.0015, (i - 5.5) * STEP + 0.012)])
	part(Ironwork.join(pieces), Vector3.ZERO, under).visibility_range_end = 6.0
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	for i: int in ROWS:
		var at := Vector3(-0.073 if cipher else 0.142, 0.0026, (i - 5.5) * STEP + 0.012)
		if cipher:
			var glyph := Sprite3D.new()
			glyph.texture = load("res://art/grand_library/rare/glyphs.png")
			glyph.region_enabled = true
			glyph.region_rect = Rect2(glyphs.find(rows[i][0]) * 128, 0, 128, 128)
			glyph.pixel_size = 0.023 / 128.0
			glyph.modulate = Color("3a2c1c")
			glyph.transform = Transform3D(flat, at)
			glyph.visibility_range_end = 3.0
			under.add_child(glyph)
		else:
			var letter := words(String(rows[i][0]), 0.014, at, Color("f0e2b8"), "serif", under)
			letter.basis = flat
			letter.visibility_range_end = 3.0
	var label := words(title, 0.013, Vector3(0.0, 0.0026, -0.146) if cipher else Vector3(0.1, 0.0026, -0.138), Color("5a4630") if cipher else Color("a0402c"), "serif_italic", under)
	label.basis = flat
	label.visibility_range_end = 3.0


func _show() -> void:
	for i: int in _cards.size():
		_cards[i].visible = i == card
	_slide.position.x = 0.012 + out * 0.17


func change(step: int) -> void:
	card = posmod(card + step, NAMES.size())
	out = 1.0
	_goal = 1.0
	sound("lib_rare_click", Vector3(0, 0.1, 0), -14.0, 1.3)
	_show()


func slide_to(goal: float) -> void:
	if goal == _goal:
		return
	_goal = goal
	sound("lib_rare_drawer", Vector3(0, 0.1, 0), -18.0, 1.6)
	if goal == 0.0:
		var name_ := NAMES[card]
		tried[name_] = true
		Captions.say(self, VERDICTS[name_] if tried.size() < NAMES.size() or name_ != "German" else VERDICTS[name_] + " That was the last card.", 6.0)


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		change(1)
	elif event.is_action_pressed(&"left"):
		change(-1)
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		slide_to(1.0 - _goal)


func _grip() -> void:
	slide_to(1.0 - _goal)


func _work(delta: float, _held: bool) -> void:
	out = lerpf(out, _goal, 1.0 - exp(-7.0 * delta))
	_slide.position.x = 0.012 + out * 0.17


func _stopped() -> void:
	out = _goal
	_show()
