class_name CathedralBellsSheet
extends Control
## What the ringers' lantern shows: the rows going by, the blue line of the bell in the
## player's hands, and eight lamps, one for each place, with the next one to ring lit.

const SIZE := Vector2i(800, 600)
const INK := Color("2a241c")
const BLUE := Color("1f3f94")
const RED := Color("9c3a30")
const GOLD := Color("e09a2c")
const LEFT := 150.0
const STEP := 72.0
const TOP := 112.0
const ROW := 46.0
const LAMPS := 536.0

var ring: CathedralBellsRing


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("e4d8b8"))
	draw_rect(Rect2(14, 14, SIZE.x - 28, SIZE.y - 28), Color("8a7444"), false, 3.0)
	var bold := Lettering.font("serif_bold")
	var plain := Lettering.font("serif")
	draw_string(bold, Vector2(0, 62), ring.title(), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 40, INK)
	draw_string(plain, Vector2(0, 94), ring.remark(), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 26, INK.lerp(Color("e4d8b8"), 0.15))
	var now := ring.row
	var mine := ring.mine
	var first := clampi(now - 2, 0, maxi(ring.rows.size() - 8, 0))
	if ring.is_ringing():
		draw_rect(Rect2(LEFT - 50, TOP + (now - first) * ROW, STEP * 7 + 100, ROW), Color("f4ecd2"))
		for bell: int in ([1, mine] if mine > 1 else [1]):
			var line := PackedVector2Array()
			for i: int in 8:
				if first + i < ring.rows.size():
					line.append(Vector2(LEFT + ring.rows[first + i].find(bell) * STEP, TOP + (i + 0.5) * ROW))
			if line.size() > 1:
				draw_polyline(line, BLUE if bell == mine else RED, 9.0 if bell == mine else 3.0, true)
		for i: int in 8:
			if first + i >= ring.rows.size():
				break
			for place: int in 8:
				var bell: int = ring.rows[first + i][place]
				var at := Vector2(LEFT + place * STEP, TOP + (i + 0.5) * ROW)
				if bell == mine:
					draw_circle(at, 19.0, BLUE)
				var tint := Color("f4ecd2") if bell == mine else RED if bell == 1 else INK
				tint.a = 0.4 if first + i < now and bell != mine else 1.0
				draw_string(bold, at + Vector2(-20, 12), str(bell), HORIZONTAL_ALIGNMENT_CENTER, 40, 34, tint)
	else:
		var y := 170.0
		for words: String in ring.advice():
			draw_string(plain, Vector2(60, y), words, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 120, 32, INK)
			y += 48.0
	for place: int in 8:
		var at := Vector2(LEFT + place * STEP, LAMPS)
		var struck := ring.is_ringing() and place < ring.struck
		draw_circle(at, 25.0, INK)
		draw_circle(at, 21.0, Color("d8c79a") if struck else Color("5a4e3a"))
		if ring.is_ringing() and mine > 0 and place == ring.my_place():
			draw_circle(at, 21.0, GOLD if ring.is_due() else BLUE)
			draw_arc(at, 31.0, 0.0, TAU, 40, GOLD if ring.is_due() else BLUE, 5.0, true)
		draw_string(plain, at + Vector2(-25, 10), str(place + 1), HORIZONTAL_ALIGNMENT_CENTER, 50, 28, INK if struck else Color("e4d8b8"))
