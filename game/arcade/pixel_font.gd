class_name PixelFont
## A 5 by 7 dot alphabet for arcade screens and signs.

const WIDTH := 6 # With the gap after each letter.
const HEIGHT := 7

## Seven rows a letter, top first. The highest of five bits is the left dot.
const DOTS: Dictionary[String, Array] = {
	"A": [14, 17, 17, 31, 17, 17, 17], "B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14], "D": [30, 17, 17, 17, 17, 17, 30],
	"E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 14], "H": [17, 17, 17, 31, 17, 17, 17],
	"I": [14, 4, 4, 4, 4, 4, 14], "J": [7, 2, 2, 2, 2, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17], "N": [17, 25, 21, 19, 17, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14], "P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13], "R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30], "T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14], "V": [17, 17, 17, 17, 17, 10, 4],
	"W": [17, 17, 17, 21, 21, 27, 17], "X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4], "Z": [31, 1, 2, 4, 8, 16, 31],
	"0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 6, 8, 16, 31], "3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
	"6": [6, 8, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14], "9": [14, 17, 17, 15, 1, 2, 12],
	".": [0, 0, 0, 0, 0, 12, 12], ",": [0, 0, 0, 0, 12, 4, 8],
	":": [0, 12, 12, 0, 12, 12, 0], "!": [4, 4, 4, 4, 4, 0, 4],
	"?": [14, 17, 1, 2, 4, 0, 4], "-": [0, 0, 0, 31, 0, 0, 0],
	"+": [0, 4, 4, 31, 4, 4, 0], "/": [1, 1, 2, 4, 8, 16, 16],
	"'": [4, 4, 8, 0, 0, 0, 0], "(": [2, 4, 8, 8, 8, 4, 2],
	")": [8, 4, 2, 2, 2, 4, 8], "%": [24, 25, 2, 4, 8, 19, 3],
	"*": [0, 21, 14, 31, 14, 21, 0], "=": [0, 0, 31, 0, 31, 0, 0],
	"<": [2, 4, 8, 16, 8, 4, 2], ">": [8, 4, 2, 1, 2, 4, 8],
}

static var _sheet: ImageTexture
static var _places: Dictionary[String, Rect2] = {}


static func width(text: String, size := 1.0) -> float:
	return maxf(text.length() * WIDTH - 1, 0) * size


## Draws text on a canvas item. `align` is 0 for left, 0.5 for centered, 1 for right.
static func draw(on: CanvasItem, text: String, at: Vector2, color: Color, size := 1.0, align := 0.0) -> void:
	_make_sheet()
	at.x -= roundf(width(text, size) * align)
	for letter: String in text.to_upper():
		if _places.has(letter):
			on.draw_texture_rect_region(_sheet, Rect2(at, Vector2(5, HEIGHT) * size), _places[letter], color)
		at.x += WIDTH * size


## Stamps text into a picture.
static func stamp(on: Image, text: String, at: Vector2i, color: Color, size := 1) -> void:
	for letter: String in text.to_upper():
		if DOTS.has(letter):
			for row: int in HEIGHT:
				for column: int in 5:
					if DOTS[letter][row] & (16 >> column):
						on.fill_rect(Rect2i(at + Vector2i(column, row) * size, Vector2i.ONE * size), color)
		at.x += WIDTH * size


static func _make_sheet() -> void:
	if _sheet != null:
		return
	var picture := Image.create_empty(DOTS.size() * WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	var x := 0
	for letter: String in DOTS:
		stamp(picture, letter, Vector2i(x, 0), Color.WHITE)
		_places[letter] = Rect2(x, 0, 5, HEIGHT)
		x += WIDTH
	_sheet = ImageTexture.create_from_image(picture)
