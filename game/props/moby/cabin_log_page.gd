class_name MobyCabinLogPage
extends Control
## Two facing pages of the ship's log, written from what the player has done.
## Each entry has a whale stamped beside it, as real whaling logs do: a whole
## whale, or only his tail when he got away.

const PIXELS := Vector2(1536, 1040)
const HALF := 768.0
const EACH := 3 ## Entries on a page.
const INK := Color("2a2230")
const STAMP_INK := Color("241c1a")
const RULE := Color(0.32, 0.42, 0.55, 0.3)
const CELL := 256.0
enum { SPERM, RIGHT, HUMPBACK, FINBACK, NARWHAL, SMALL, TAIL, BONES, COD, WHITE }
const STAMPS: Dictionary[String, int] = {
	"articles": SPERM, "chowder": COD, "sermon": RIGHT, "bed": HUMPBACK, "gam": SMALL, "capstan": FINBACK, "helm": SPERM, "lookout": TAIL,
	"sails": FINBACK, "scrimshaw": NARWHAL, "cetology": SMALL, "try_works": RIGHT, "candles": SPERM, "leak": TAIL, "harpoon": TAIL, "coffin": HUMPBACK,
	"chart": TAIL, "doubloon": SPERM, "bower": BONES, "deep": TAIL, "chase": WHITE,
}
const NUMBERS: Array[String] = ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen",
	"Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen", "Twenty", "Twenty-one"]

var entries: Array = []
var spread := 0

var _stamps: Texture2D = load("res://art/textures/moby_cabin/stamps.png")


## The entries and then the page that counts the blank leaves.
static func spreads(count: int) -> int:
	return floori(count / float(EACH * 2)) + 1


func last_words() -> String:
	var blank := Pequod.LOG.size() - entries.size()
	if blank <= 0:
		return "The log is full. It wants only the Captain's name, and he will not sign it."
	if entries.is_empty():
		return "Nothing is entered yet. Twenty-one leaves are blank."
	return "One leaf is blank." if blank == 1 else "%s leaves are blank." % NUMBERS[mini(blank, NUMBERS.size() - 1)]


func _draw() -> void:
	for side: int in 2:
		draw_set_transform(Vector2(side * HALF, 0))
		_draw_page(side, spread * 2 + side)
	draw_set_transform(Vector2.ZERO)


func _draw_page(side: int, number: int) -> void:
	var hand := Lettering.font("hand")
	var serif := Lettering.font("serif")
	var paper := Color("e6dabb")
	draw_rect(Rect2(0, 0, HALF, PIXELS.y), paper)
	for k: int in 26: # The gutter's shadow, and the browned edge
		var dark := Color(0.23, 0.15, 0.07, 0.011 * (26 - k) * 0.55)
		draw_rect(Rect2((HALF - 5.0 * (k + 1)) if side == 0 else 5.0 * k, 0, 5, PIXELS.y), dark)
	for k: int in 10:
		var dark := Color(0.35, 0.22, 0.08, 0.018 * (10 - k))
		draw_rect(Rect2((4.0 * k) if side == 0 else HALF - 4.0 * (k + 1), 0, 4, PIXELS.y), dark)
	for y: int in range(150, int(PIXELS.y) - 40, 46):
		draw_line(Vector2(36, y), Vector2(HALF - 36, y), RULE, 1.5)
	for x: float in [226.0, 232.0]:
		draw_line(Vector2(x, 104), Vector2(x, PIXELS.y - 44), Color(0.62, 0.22, 0.18, 0.35), 1.5)
	draw_string(serif, Vector2(0, 62), "Remarks on board Ship Pequod" if side == 0 else "Friday, December 24, 1841", HORIZONTAL_ALIGNMENT_CENTER, HALF, 34, INK)
	draw_line(Vector2(36, 96), Vector2(HALF - 36, 96), Color(INK, 0.7), 2.0)
	for k: int in EACH:
		var index := number * EACH + k
		var top := 118.0 + k * 300.0
		if index < entries.size():
			_draw_entry(hand, String(entries[index]), top, index)
		elif index == entries.size() or (number * EACH > entries.size() and k == 0 and side == 0):
			draw_multiline_string(hand, Vector2(250, top + 74), last_words(), HORIZONTAL_ALIGNMENT_LEFT, HALF - 296, 50, 4, Color(INK, 0.8))
			break


func _draw_entry(hand: Font, id: String, top: float, index: int) -> void:
	var cell: int = STAMPS.get(id, SPERM)
	var from := Rect2(Vector2(cell % 5, floori(cell / 5.0)) * CELL, Vector2.ONE * CELL)
	var lean := 0.09 * sin(index * 2.3 + id.length()) # Nobody stamps straight.
	draw_set_transform_matrix(get_page_transform(index) * Transform2D(lean, Vector2(130, top + 96)))
	draw_texture_rect_region(_stamps, Rect2(-98, -108, 196, 196), from, Color(STAMP_INK, 0.92))
	draw_set_transform_matrix(get_page_transform(index))
	draw_multiline_string(hand, Vector2(250, top + 74), String(Pequod.LOG.get(id, "")), HORIZONTAL_ALIGNMENT_LEFT, HALF - 296, 52, 4, INK)
	draw_string(hand, Vector2(56, top + 226), "He got away." if cell == TAIL else "", HORIZONTAL_ALIGNMENT_LEFT, 170, 32, Color(INK, 0.75))


func get_page_transform(index: int) -> Transform2D:
	return Transform2D(0, Vector2((floori(index / float(EACH)) % 2) * HALF, 0))
