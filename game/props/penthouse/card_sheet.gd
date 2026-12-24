class_name PenthouseCards
extends Control
## Draws all fifty-two cards and their back once, thirteen to a row, for the
## card table. Suits run spades, hearts, diamonds, clubs.

const CELL := Vector2(96, 134)
const RANKS: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
## Where the spots go, in halves of the card, for each number from ace to ten.
const SPOTS: Array[Array] = [
	[[0, 0]],
	[[0, -1], [0, 1]],
	[[0, -1], [0, 0], [0, 1]],
	[[-1, -1], [1, -1], [-1, 1], [1, 1]],
	[[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]],
	[[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]],
	[[-1, -1], [1, -1], [0, -0.5], [-1, 0], [1, 0], [-1, 1], [1, 1]],
	[[-1, -1], [1, -1], [0, -0.5], [-1, 0], [1, 0], [0, 0.5], [-1, 1], [1, 1]],
	[[-1, -1], [1, -1], [-1, -0.33], [1, -0.33], [0, 0], [-1, 0.33], [1, 0.33], [-1, 1], [1, 1]],
	[[-1, -1], [1, -1], [0, -0.67], [-1, -0.33], [1, -0.33], [-1, 0.33], [1, 0.33], [0, 0.67], [-1, 1], [1, 1]],
]
const PAPER := Color("efe6d0")
const RED := Color("a03020")
const BLACK := Color("1b1a1c")
const BRASS := Color("b88a44")
const GREEN := Color("1d4a40")


func _init() -> void:
	size = Vector2(CELL.x * 13, CELL.y * 5)


func _draw() -> void:
	for card: int in 52:
		_card(Vector2(card % 13, card / 13) * CELL, card / 13, card % 13)
	_back(Vector2(0, 4) * CELL)


func _card(at: Vector2, suit: int, rank: int) -> void:
	draw_rect(Rect2(at, CELL), PAPER)
	draw_rect(Rect2(at + Vector2.ONE, CELL - Vector2.ONE * 2), Color("c8b998"), false, 1.5)
	var ink := RED if suit == 1 or suit == 2 else BLACK
	var font := Lettering.font("serif_bold")
	for turned: bool in [false, true]:
		draw_set_transform(at + CELL if turned else at, PI if turned else 0.0)
		draw_string(font, Vector2(4, 25), RANKS[rank], HORIZONTAL_ALIGNMENT_CENTER, 24, 25, ink)
		_suit(Vector2(16, 38), 8.5, suit, ink)
	draw_set_transform(Vector2.ZERO)
	var middle := at + CELL / 2.0
	if rank < 10:
		var big := 21.0 if rank == 0 else 9.5
		for spot: Array in SPOTS[rank]:
			_suit(middle + Vector2(spot[0], spot[1]) * Vector2(17, 40), big, suit, ink)
		return
	# Court cards: a stepped frame, a fan and a letter. No faces.
	draw_rect(Rect2(middle - Vector2(26, 45), Vector2(52, 90)), ink, false, 2.0)
	draw_rect(Rect2(middle - Vector2(22, 49), Vector2(44, 98)), BRASS, false, 1.5)
	for up: float in [-1.0, 1.0]:
		for i: int in 9:
			var way := Vector2.from_angle(PI * (i + 0.5) / 9.0) * Vector2(1, up)
			draw_line(middle + Vector2(0, 6 * up) + way * 16, middle + Vector2(0, 6 * up) + way * (33 if i % 2 == 0 else 28), BRASS if rank != 11 else ink, 2.0)
	draw_circle(middle, 19, GREEN if rank == 12 else (Color("6a2a1c") if rank == 11 else Color("2b3a4c")))
	draw_arc(middle, 19, 0, TAU, 32, BRASS, 2.0)
	draw_string(Lettering.font("deco"), middle + Vector2(-20, 10), RANKS[rank], HORIZONTAL_ALIGNMENT_CENTER, 40, 28, PAPER)


func _suit(at: Vector2, big: float, suit: int, ink: Color) -> void:
	match suit:
		0:
			_heart(at + Vector2(0, -0.1 * big), big, ink, -1.0)
			_stem(at, big, ink)
		1:
			_heart(at, big, ink, 1.0)
		2:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -big * 1.15), at + Vector2(big * 0.8, 0), at + Vector2(0, big * 1.15), at + Vector2(-big * 0.8, 0)]), ink)
		_:
			for lobe: Vector2 in [Vector2(0, -0.5), Vector2(-0.5, 0.18), Vector2(0.5, 0.18)]:
				draw_circle(at + lobe * big, big * 0.46, ink)
			draw_circle(at, big * 0.3, ink)
			_stem(at, big, ink)


func _heart(at: Vector2, big: float, ink: Color, up: float) -> void:
	for side: float in [-1.0, 1.0]:
		draw_circle(at + Vector2(side * 0.44, -0.35 * up) * big, big * 0.5, ink)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.9, -0.12 * up) * big, at + Vector2(0, -0.4 * up) * big, at + Vector2(0.9, -0.12 * up) * big, at + Vector2(0, 1.0 * up) * big]), ink)


func _stem(at: Vector2, big: float, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, 0.1 * big), at + Vector2(0.38, 1.0) * big, at + Vector2(-0.38, 1.0) * big]), ink)


func _back(at: Vector2) -> void:
	draw_rect(Rect2(at, CELL), PAPER)
	draw_rect(Rect2(at + Vector2(5, 5), CELL - Vector2(10, 10)), GREEN)
	draw_rect(Rect2(at + Vector2(9, 9), CELL - Vector2(18, 18)), BRASS, false, 1.5)
	for row: int in 5: # The wallpaper's fans.
		for i: int in 3:
			var foot := at + Vector2(20 + i * 28, 34 + row * 22)
			for ring: float in [6.0, 10.0, 14.0]:
				draw_arc(foot, ring, PI, TAU, 14, BRASS, 1.2)
