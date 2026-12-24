class_name HauntedHymnBoard
extends HauntedProp
## Three hymn numbers on cards that slide into a board. The ones Josiah wants are
## marked in the hymnal in the pews.

const ROWS: Array[float] = [0.232, -0.008, -0.248]
const CARD := Vector3(0.115, 0.15, 0.004)

var numbers: Array[int] = [40, 112, 3]

var _cards: Array[Array] = []
var _pointer: Node3D
var _row := 0
var _station: PropStation


func _ready() -> void:
	remember()
	words("HYMNS", 0.055, Vector3(0, 0.375, 0.04), Color("c9a45c"), "deco")
	for row: int in ROWS.size():
		var line: Array[Label3D] = []
		for i: int in 3:
			var at := Vector3((i - 1) * 0.135, ROWS[row], 0.044)
			box(CARD, at, "#e8dfc8 r0.9")
			line.append(words("0", 0.17, at + Vector3(0, -0.004, 0.004), Color("1a1216"), "serif_bold"))
		_cards.append(line)
	_pointer = pivot(Vector3.ZERO)
	for way: float in [-1.0, 1.0]:
		var tip := lathe([Vector2(0, 0), Vector2(0.016, 0.0), Vector2(0, 0.04)], Vector3(way * 0.262, 0, 0.05), "haunted_brass", _pointer)
		tip.rotation.z = way * PI / 2.0
	_station = station("Change the hymn numbers", "[0]-[9]  Slide in a card      [W] [S]  Row", Vector3(0.6, 0.92, 0.1), Vector3(0, 0, 0.04), Vector3(0, 0.0, 1.15), Vector3(0, 0.02, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _pointer.visible = true)
	_station.finished.connect(_on_finished, CONNECT_DEFERRED)
	_pointer.visible = false
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"ui_up"):
		_row = maxi(_row - 1, 0)
		_show()
	elif event.is_action_pressed(&"back") or event.is_action_pressed(&"ui_down"):
		_row = mini(_row + 1, 2)
		_show()
	elif event is InputEventKey and event.is_pressed():
		var letter := char((event as InputEventKey).unicode)
		if letter.is_valid_int():
			slide_in(letter.to_int())


## Puts a card in at the right of the row in use. The others move left.
func slide_in(digit: int) -> void:
	numbers[_row] = (numbers[_row] * 10 + digit) % 1000
	sound("haunted_trade_slot", Vector3(0, ROWS[_row], 0.05), -8.0, randf_range(0.94, 1.08))
	_show()
	check()


func choose_row(row: int) -> void:
	_row = row
	_show()


## Any order counts.
func check() -> bool:
	var wanted: Array = HauntedService.data().hymns
	for number: float in wanted:
		if not int(number) in numbers:
			return false
	if not HauntedService.is_done(self, "hymns"):
		HauntedService.finish(self, "hymns")
		if _station.in_use():
			_station.say_hint("Those are his three.")
	return true


func _on_finished() -> void:
	_pointer.visible = false
	if not is_inside_tree():
		return
	if not check():
		Captions.say(self, "His three hymns are marked in the hymnal, on the front pew.")


func _show() -> void:
	_pointer.position.y = ROWS[_row]
	for row: int in 3:
		var text := "%03d" % numbers[row]
		for i: int in 3:
			(_cards[row][i] as Label3D).text = text[i]


func capture() -> Variant:
	return numbers


func restore(state: Variant) -> void:
	for i: int in 3:
		numbers[i] = int(state[i])
	_show()
