class_name MobyTownMail
extends Prop
## The mail for other ships. Every whale-ship takes out letters for ships she may meet, and here they
## wait to be sorted, damp, into ten bags. The ink has run, so the player reads each one and works
## out whose it is. A wrong bag gives the letter back and a little more of the address.
##
## The letters are in data/moby_dick/town_letters.json.

const WORDS := "res://data/moby_dick/town_letters.json"
const ACROSS := 5
const SLOT := Vector2(0.372, 0.635)
const FIRST := Vector3(-0.744, 1.09, 0.02)
const LETTER := Vector2(0.21, 0.255)
const HELD_AT := Vector3(0.0, 1.03, 0.62)

var station_here: PropStation
## How many letters are in their bags.
var sorted_out := 0
var chosen := 2
var misses := 0

var _letters: Array = []
var _bags: Array[Node3D] = []
var _letter: Node3D
var _to: Label3D
var _text: Label3D
var _marker: MeshInstance3D
var _pile: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	_letters = Building.read_json(WORDS).letters
	for i: int in 10:
		var bag := pivot(_spot(i))
		part(_bag(i), Vector3.ZERO, bag)
		part(MobyTownPrint.sheet("bag_%d" % i, 0.24), Vector3(0, -0.09, 0.128), bag).visibility_range_end = 12.0
		_bags.append(bag)
	for i: int in _letters.size():
		var one := part(Blocks.box_mesh(Vector3(0.15, 0.004, 0.095), ["#c5b68e r0.95", "#b8aa86 r0.95", "#cbbd98 r0.95"][i % 3]), Vector3(-0.7 + sin(i * 2.3) * 0.012, 0.749 + i * 0.0045, 0.24 + cos(i * 1.9) * 0.01))
		one.rotation.y = sin(i * 5.1) * 0.3
		_pile.append(one)
	_letter = pivot(HELD_AT)
	_letter.rotation.x = deg_to_rad(-22)
	part(Blocks.box_mesh(Vector3(LETTER.x, LETTER.y, 0.0015), "#cdbf98 r0.95"), Vector3.ZERO, _letter)
	_to = words("", 0.0135, Vector3(0, LETTER.y / 2.0 - 0.026, 0.0015), Color("4a4236"), "script", _letter)
	_text = words("", 0.0118, Vector3(-LETTER.x / 2.0 + 0.014, LETTER.y / 2.0 - 0.046, 0.0015), Color("25284a"), "hand", _letter)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.width = (LETTER.x - 0.028) / _text.pixel_size
	_text.line_spacing = -10.0
	_letter.hide()
	_marker = part(_frame(), Vector3.ZERO)
	_marker.hide()
	station_here = station("Sort the letters", "[A] [D] [W] [S]  Choose a bag      [Space]  Put it in      [Esc]  Leave", Vector3(1.9, 1.3, 0.3), Vector3(0, 1.4, 0.05), Vector3(0, 1.42, 1.32), Vector3(0, 1.32, 0))
	station_here.field_of_view = 58.0
	station_here.began.connect(_begin)
	station_here.finished.connect(_finish)
	station_here.pressed.connect(_pressed)
	remember()
	_show()
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return sorted_out


func restore(state: Variant) -> void:
	sorted_out = clampi(int(state), 0, _letters.size())
	_show()


## Which bag the letter now being read belongs in, or -1.
func wanted() -> int:
	return int(_letters[sorted_out].bag) if sorted_out < _letters.size() else -1


func choose(bag: int) -> void:
	chosen = posmod(bag, 10)
	_marker.position = _spot(chosen) + Vector3(0, -0.08, 0.13)


## Puts the letter in the chosen bag.
func put_in() -> void:
	if _busy or wanted() < 0:
		return
	_busy = true
	var bag := _bags[chosen]
	var right := chosen == wanted()
	sound("moby_town_letter", _spot(chosen), -6.0, randf_range(0.95, 1.05))
	var home := _letter.transform
	var in_bag := Transform3D(Basis(Vector3.RIGHT, -0.5).scaled(Vector3.ONE * 0.45), bag.position + Vector3(0, 0.2, 0.1))
	var tween := create_tween()
	tween.tween_property(_letter, "transform", in_bag, 0.45).set_trans(Tween.TRANS_SINE)
	if right:
		tween.tween_property(_letter, "position:y", in_bag.origin.y - 0.14, 0.2)
		tween.tween_property(bag, "scale", Vector3(1.05, 0.97, 1.05), 0.08)
		tween.tween_property(bag, "scale", Vector3.ONE, 0.2)
	else:
		tween.tween_interval(0.25)
		tween.tween_property(_letter, "transform", home, 0.4).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_letter.transform = home
	_busy = false
	if not right:
		misses += 1
		Captions.say(self, String(_letters[sorted_out].hint))
		_read()
		return
	misses = 0
	sorted_out += 1
	_show()
	if sorted_out < _letters.size():
		_read()
		return
	_letter.hide()
	Pequod.enter(self, "gam")
	if station_here.in_use():
		await get_tree().create_timer(2.6, false).timeout
	if station_here.in_use():
		Captions.say(self, "Thus, most letters never reach their mark; and many are only received after attaining an age of two or three years or more.", 7.0)
		station_here.leave()


func _begin() -> void:
	choose(chosen)
	if wanted() < 0:
		Captions.say(self, "All in their bags. Whether they arrive is up to the four oceans.")
		station_here.say_hint("[Esc]  Leave")
		return
	_marker.show()
	_letter.show()
	_read()
	sound("page", HELD_AT, -10.0)


func _finish() -> void:
	_marker.hide()
	_letter.hide()


func _read() -> void:
	var now: Dictionary = _letters[sorted_out]
	_to.text = String(now.to if misses == 0 else now.closer)
	_text.text = String(now.text)


func _show() -> void:
	for i: int in _pile.size():
		_pile[i].visible = i < _letters.size() - sorted_out


func _pressed(event: InputEvent) -> void:
	if _busy or wanted() < 0:
		return
	var step := 0
	if event.is_action_pressed(&"left"):
		step = -1
	elif event.is_action_pressed(&"right"):
		step = 1
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		step = ACROSS
	elif event.is_action_pressed(&"fire"):
		put_in()
	if step != 0:
		choose(chosen + step)
		sound("moby_town_nib", _spot(chosen), -14.0, 0.8)


func _spot(i: int) -> Vector3:
	return FIRST + Vector3(i % ACROSS * SLOT.x, 0.635 * (1 - floori(float(i) / ACROSS)) - 0.05, 0)


## A canvas bag slumped in its pigeonhole, tied at the neck. No two sag alike.
func _bag(which: int) -> Mesh:
	var made := BowlingAssembly.new()
	var cloth: String = ["#8f8263 r1", "#857658 r1", "#978a6d r1"][which % 3]
	var fold := "#6a5d43 r1"
	var dice := RandomNumberGenerator.new()
	dice.seed = which + 3
	var lean := dice.randf_range(-7.0, 7.0)
	var full := dice.randf_range(0.86, 1.04)
	made.rounded(Vector3(0.29, 0.2, 0.22), 0.085, Vector3(0, -0.18, 0), cloth)
	made.ball(Vector3(0.28, 0.3 * full, 0.21), Vector3(sin(lean) * 0.01, -0.09, 0), cloth, Vector3(0, 0, lean), 16)
	made.ball(Vector3(0.13, 0.13, 0.12), Vector3(-0.09, -0.19, 0.04), cloth, Vector3.ZERO, 10)
	made.ball(Vector3(0.12, 0.11, 0.12), Vector3(0.09, -0.2, 0.045), cloth, Vector3.ZERO, 10)
	var neck := Vector3(-lean * 0.004, 0.055 * full, 0)
	made.lathe([Vector2(0.075, -0.03), Vector2(0.038, 0.012), Vector2(0.036, 0.03), Vector2(0.05, 0.06), Vector2(0, 0.05)], neck, cloth, Vector3.ZERO, 14)
	made.lathe([Vector2(0.03, 0.008), Vector2(0.046, 0.012), Vector2(0.046, 0.028), Vector2(0.03, 0.034)], neck, "#4b3d28 r0.95", Vector3.ZERO, 12)
	for i: int in 7: # The gathered mouth, and the creases that run down from the tie.
		var turn := i * TAU / 7.0 + dice.randf_range(-0.2, 0.2)
		var way := Vector3(sin(turn), 0, cos(turn))
		made.ball(Vector3(0.05, 0.075, 0.02), neck + way * 0.045 + Vector3(0, 0.07, 0), cloth, Vector3(-20, rad_to_deg(turn), 0), 8)
		made.tube([neck + way * 0.038, neck + way * 0.066 + Vector3(0, -0.04, 0), neck + way * 0.098 * Vector3(1, 1, 0.85) + Vector3(0, -0.1, 0)], 0.004, fold, 5)
	return made.build()


func _frame() -> Mesh:
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.29, 0.007, 0.006), Vector3(0, -0.01 + side * 0.046, 0.004), "#ffb45e g1.6")
		made.box(Vector3(0.007, 0.092, 0.006), Vector3(side * 0.1415, -0.01, 0.004), "#ffb45e g1.6")
	return made.build()
