class_name MeetingSlide
extends ColorRect
## One slide of a presentation, laid out from its data: title, points, bars, big.

const SIZE := Vector2i(1280, 720)
const NAVY := Color("16263c")
const PAPER := Color("efe8d6")
const AMBER := Color("e09a34")


func _init(data: Dictionary, number: int, count: int) -> void:
	size = SIZE
	color = NAVY if data.has("cover") else PAPER
	var ink := PAPER if data.has("cover") else NAVY
	_block(Rect2(0, 0, 18, SIZE.y), AMBER)
	if data.has("cover"):
		_words(data.cover, "serif_bold", 92, ink, Rect2(110, 220, 1060, 130))
		_block(Rect2(114, 352, 220, 6), AMBER)
		_words(data.under, "sign_light", 38, ink, Rect2(110, 384, 1060, 160))
	else:
		_words(data.title, "serif_bold", 60, ink, Rect2(80, 54, 1120, 80))
		_block(Rect2(84, 140, 150, 5), AMBER)
	var y := 190.0
	for point: String in data.get("points", []):
		_block(Rect2(86, y + 20, 14, 14), AMBER)
		_words(point, "sign_light", 40, ink, Rect2(124, y, 1070, 100))
		y += 92.0 if point.length() < 56 else 132.0
	if data.has("big"):
		_words(data.big, "bold", 210, AMBER, Rect2(80, 210, 1120, 260), true)
		_words(data.under, "sign_light", 38, ink, Rect2(80, 490, 1120, 100), true)
	if data.has("bars"):
		_bars(data.bars, ink)
	_words("HALVORSEN TATE", "sign", 20, ink.lerp(color, 0.35), Rect2(84, 668, 500, 30))
	var page := _words("%d / %d" % [number, count], "sign", 20, ink.lerp(color, 0.35), Rect2(1000, 668, 200, 30))
	page.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _bars(bars: Array, ink: Color) -> void:
	var most := 1.0
	for bar: Array in bars:
		most = maxf(most, float(bar[1]))
	var step := 1100.0 / bars.size()
	for i: int in bars.size():
		var high := 330.0 * float(bars[i][1]) / most
		var x := 90.0 + i * step
		_block(Rect2(x, 590.0 - high, step * 0.62, high), AMBER if i == bars.size() - 1 else Color("35537c"))
		_words(str(int(bars[i][1])), "sign", 30, ink, Rect2(x, 548.0 - high, step * 0.62, 40), true)
		_words(bars[i][0], "sign_light", 28, ink, Rect2(x - 20, 600, step * 0.62 + 40, 40), true)
	_block(Rect2(84, 590, 1110, 3), ink)


func _block(area: Rect2, tint: Color) -> void:
	var made := ColorRect.new()
	made.color = tint
	made.position = area.position
	made.size = area.size
	add_child(made)


func _words(text: String, font: String, points: int, tint: Color, area: Rect2, center := false) -> Label:
	var label := Label.new()
	label.text = text
	label.position = area.position
	label.size = area.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	Lettering.apply(label, font, points, tint)
	add_child(label)
	return label
