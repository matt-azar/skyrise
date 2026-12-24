class_name Office80Card
extends Control
## One index card, typed, with whatever has been written on it since.

const SIZE := Vector2i(1000, 600)

var _dice := RandomNumberGenerator.new()
var _worn := 0.0


func _init(card: Dictionary) -> void:
	size = SIZE
	_dice.seed = hash(String(card.name) + String(card.get("typed", "")))
	_worn = _dice.randf()
	var title := String(card.name)
	_words(title.to_upper(), "typed", 56 if title.length() < 22 else 42, Vector2(64, 34), Color("26241f"))
	var y := 142.0
	for row: Array in [["Policy", "policy"], ["Class", "kind"], ["Sum", "sum"], ["Born", "born"]]:
		if card.has(row[1]):
			_words(row[0], "typed", 28, Vector2(66, y + 5), Color("8c3b2c"))
			_words(card[row[1]], "typed", 34, Vector2(210 + _dice.randf_range(-3, 3), y), Color("26241f"))
			y += 52
	if card.has("file"):
		_words("FILE", "typed", 28, Vector2(740, 138), Color("8c3b2c"))
		_words(card.file, "typed", 58, Vector2(720, 170), Color("26241f"))
	y = maxf(y + 6, 250.0 if card.has("file") else 0.0)
	for line: String in card.get("lines", []):
		var label := _words(line, "typed", 32, Vector2(66, y), Color("26241f"))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size.x = 860
		y += 46 * (1 + line.length() / 50)
	if card.has("see"):
		_words("See  " + String(card.see).to_upper(), "typed", 40, Vector2(66, y + 24), Color("7a2a22"))
	if card.has("hand"):
		var note := _words(card.hand, "hand", 62, Vector2(90 + _dice.randf_range(0, 90), 452), Color("25356b") if _dice.randf() < 0.75 else Color("9a2f28"))
		note.rotation = _dice.randf_range(-0.05, 0.01)
	_words(card.get("typed", ""), "typed", 22, Vector2(812, 552), Color("6b6455"))
	if card.has("stamp"):
		var stamp := _words(card.stamp, "bold", 84, Vector2(640, 330 + _dice.randf_range(-20, 20)), Color("b0302a", 0.62))
		stamp.rotation = _dice.randf_range(-0.22, -0.08)


func _words(text: String, font: String, points: int, at: Vector2, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at + Vector2(0, _dice.randf_range(-2, 2))
	label.rotation = _dice.randf_range(-0.004, 0.004)
	Lettering.apply(label, font, points, color)
	add_child(label)
	return label


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("eee4c8").darkened(_worn * 0.08))
	for i: int in 9:
		draw_line(Vector2(0, 178 + i * 47), Vector2(SIZE.x, 178 + i * 47), Color("9fb4c4", 0.45), 2.0)
	draw_line(Vector2(0, 118), Vector2(SIZE.x, 118), Color("c0504a", 0.8), 3.0)
	draw_line(Vector2(44, 0), Vector2(44, SIZE.y), Color("c0504a", 0.5), 2.0)
	for i: int in 14: # Thumbed edges.
		draw_rect(Rect2(i * 3, i * 3, SIZE.x - i * 6, SIZE.y - i * 6), Color(0.36, 0.26, 0.14, 0.03), false, 4.0)
	if _worn > 0.8: # Somebody's cup.
		var at := Vector2(260 + _worn * 520, 330)
		draw_arc(at, 128, _worn * 9.0, _worn * 9.0 + 5.4, 48, Color("7a4a20", 0.2), 9.0, true)
		draw_arc(at + Vector2(3, 2), 121, _worn * 7.0, _worn * 7.0 + 3.9, 48, Color("7a4a20", 0.14), 4.0, true)
	draw_circle(Vector2(SIZE.x / 2.0, 556), 25, Color("20180f"), true, -1.0, true)
	draw_arc(Vector2(SIZE.x / 2.0, 556), 26, 0, TAU, 32, Color("b8a988"), 3.0, true)
