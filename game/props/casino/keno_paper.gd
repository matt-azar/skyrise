class_name CasinoKenoPaper
extends Node3D
## A keno ticket: eighty numbers to mark with a crayon, a price, and the stamp of the game it
## was handed in for. It lies face up with its top toward -Z.

const PIXELS := Vector2i(680, 860)
const SIZE := Vector2(0.17, 0.215)
const MOST := 10
const PRICES: Array[int] = [5, 10, 25]
const CORNER := Vector2(40, 176)
const CELL := Vector2(60, 66)
const GAP := 42.0

## What each catch pays for every chip bet, by how many numbers were marked. The house's own
## table, and about as generous as any in town in 1962: three chips in every four come back.
const PAYS: Dictionary = {
	1: {1: 3},
	2: {2: 12},
	3: {2: 1, 3: 42},
	4: {2: 1, 3: 4, 4: 112},
	5: {3: 2, 4: 20, 5: 480},
	6: {3: 1, 4: 4, 5: 88, 6: 1480},
	7: {4: 2, 5: 24, 6: 360, 7: 5000},
	8: {5: 9, 6: 92, 7: 1480, 8: 18000},
	9: {5: 4, 6: 43, 7: 300, 8: 4000, 9: 20000},
	10: {5: 2, 6: 20, 7: 132, 8: 960, 9: 3800, 10: 20000},
}
const LIMIT := 25000 # The most one ticket can pay.

## The crayon's line over each marked number.
var strokes: Dictionary[int, PackedVector2Array] = {}
var price := PRICES[0]
var game := 0 ## The game it is stamped for, or 0.
var drawn: Array[int] = [] ## Numbers called so far, shown on a stamped ticket.
var cursor := 0
var live := PackedVector2Array() ## The line being drawn.

var _face: MeshInstance3D


func _ready() -> void:
	var art := Drawing.new()
	art.ticket = self
	_face = CasinoKenoKit.canvas(self, art, PIXELS, SIZE, 0.2)
	_face.rotation.x = -PI / 2.0
	_face.position.y = 0.0015


func redraw() -> void:
	if _face != null:
		CasinoKenoKit.redraw(_face)


func marks() -> Array[int]:
	var made: Array[int] = []
	made.assign(strokes.keys())
	made.sort()
	return made


func catches() -> int:
	return strokes.keys().filter(func(number: int) -> bool: return drawn.has(number)).size()


static func pays(marked: int, caught: int, bet: int) -> int:
	return mini(int((PAYS.get(marked, {}) as Dictionary).get(caught, 0)) * bet, LIMIT)


static func corner(number: int) -> Vector2:
	var row := (number - 1) / 10
	return CORNER + Vector2((number - 1) % 10 * CELL.x, row * CELL.y + (GAP if row > 3 else 0.0))


## The number at a point of the drawing, or 0.
static func number_at(at: Vector2) -> int:
	var spot := at - CORNER
	var low := spot.y >= CELL.y * 4.0 + GAP
	if not low and spot.y >= CELL.y * 4.0:
		return 0
	var row := floori((spot.y - (GAP if low else 0.0)) / CELL.y)
	var column := floori(spot.x / CELL.x)
	return row * 10 + column + 1 if row >= 0 and row < 8 and column >= 0 and column < 10 else 0


## The place of a number on the paper, in metres from its middle.
static func place(number: int) -> Vector3:
	return on_paper(corner(number) + CELL / 2.0)


static func on_paper(at: Vector2) -> Vector3:
	var share := at / Vector2(PIXELS) - Vector2.ONE * 0.5
	return Vector3(share.x * SIZE.x, 0.002, share.y * SIZE.y)


## Marks a number with this line, or with a quick cross. A second mark takes it back.
## False if there are ten already.
func mark(number: int, line := PackedVector2Array()) -> bool:
	if strokes.has(number):
		strokes.erase(number)
	elif strokes.size() >= MOST:
		return false
	else:
		strokes[number] = line if line.size() > 2 else _cross(number)
	redraw()
	return true


func wipe() -> void:
	strokes.clear()
	drawn.clear()
	game = 0
	redraw()


func pick(count: int) -> void:
	strokes.clear()
	var all: Array = range(1, 81)
	all.shuffle()
	for number: int in all.slice(0, count):
		strokes[number] = _cross(number)
	redraw()


func write_down() -> Dictionary:
	return {"marks": marks(), "price": price}


func read(from: Dictionary) -> void:
	strokes.clear()
	for number: Variant in from.get("marks", []):
		strokes[int(number)] = _cross(int(number))
	price = int(from.get("price", PRICES[0]))
	redraw()


static func _cross(number: int) -> PackedVector2Array:
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 977
	var from := corner(number)
	var line := PackedVector2Array()
	for spot: Vector2 in [Vector2(0.2, 0.2), Vector2(0.8, 0.78), Vector2(0.52, 0.5), Vector2(0.8, 0.2), Vector2(0.2, 0.82)]:
		line.append(from + (spot + Vector2(luck.randf_range(-0.09, 0.09), luck.randf_range(-0.09, 0.09))) * CELL)
	return line


class Drawing extends Control:
	const WAX := Color(0.07, 0.06, 0.08, 0.86)
	const PRINT := Color("7a2a26")

	var ticket: CasinoKenoPaper

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("f0e6cc"))
		draw_rect(Rect2(Vector2(16, 16), size - Vector2(32, 32)), PRINT, false, 3.0)
		CasinoKenoKit.write(self, "DESERT COMET", Vector2(250, 56), 46, "sign", PRINT, 380.0)
		CasinoKenoKit.write(self, "KENO", Vector2(250, 112), 62, "sign", PRINT)
		draw_rect(Rect2(470, 34, 170, 104), PRINT, false, 2.0)
		CasinoKenoKit.write(self, "CHIPS BET", Vector2(555, 50), 18, "sign_light", PRINT)
		CasinoKenoKit.write(self, str(ticket.price), Vector2(555, 98), 76, "hand", Color("20242e"))
		CasinoKenoKit.write(self, "MARK 1 TO 10 NUMBERS", Vector2(340, 158), 20, "sign_light", PRINT)
		for number: int in range(1, 81):
			var at := ticket.corner(number)
			draw_rect(Rect2(at, CELL), PRINT, false, 1.5)
			CasinoKenoKit.write(self, str(number), at + CELL / 2.0, 32, "sign", PRINT)
			if ticket.cursor == number:
				draw_rect(Rect2(at, CELL).grow(-3), Color(0.1, 0.55, 0.55, 0.35))
				draw_rect(Rect2(at, CELL).grow(-3), Color(0.05, 0.4, 0.42), false, 4.0)
		CasinoKenoKit.write(self, "THE COMET COMES BACK. SO WILL YOUR NUMBER.", Vector2(340, CORNER.y + CELL.y * 4.0 + GAP / 2.0), 18, "sign_light", PRINT)
		for number: int in ticket.strokes:
			_wax(ticket.strokes[number])
			if ticket.drawn.has(number):
				var middle := ticket.corner(number) + CELL / 2.0
				draw_circle(middle, 21.0, Color("1c1a18")) # Punched.
				CasinoKenoKit.write(self, str(number), middle, 24, "sign", Color("ffd27a"))
		_wax(ticket.live)
		CasinoKenoKit.write(self, "%d MARKED" % ticket.strokes.size(), Vector2(48, 786), 24, "sign_light", PRINT, 0.0, false)
		CasinoKenoKit.write(self, "Tickets are paid after each game.", Vector2(48, 820), 20, "serif", PRINT, 0.0, false)
		if ticket.game > 0:
			draw_set_transform(Vector2(520, 780), -0.12)
			draw_rect(Rect2(-125, -42, 250, 84), Color(0.12, 0.2, 0.5, 0.75), false, 5.0)
			CasinoKenoKit.write(self, "GAME %d" % ticket.game, Vector2.ZERO, 46, "bold", Color(0.12, 0.2, 0.5, 0.8), 230.0)
			draw_set_transform(Vector2.ZERO)

	## A thick, broken line, as wax leaves on paper.
	func _wax(line: PackedVector2Array) -> void:
		if line.size() < 2:
			return
		draw_polyline(line, WAX, 11.0, true)
		for spot: Vector2 in [line[0], line[-1]]:
			draw_circle(spot, 5.5, WAX)
		draw_polyline(line, Color(0.94, 0.9, 0.8, 0.16), 2.0)
