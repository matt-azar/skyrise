extends ArcadeGame
## Building with steel. A crane swings a beam, and the button lets it go. What hangs
## over the story below is cut off, so a careless builder ends with a narrow tower.
## Forty stories finish the building, and the next one swings faster.

const STORY := 18.0
const FIRST := 124.0 # How wide the street-level story is.
const HOOK_Y := 58.0
const STANDS := 214.0 # Where the top of the tower stays on the screen.
const GRAVITY := 0.22
const TRUE_BY := 2.5 ## A beam this near to straight counts as straight.
const GROWS := 5.0 ## What three straight beams in a row give back.
const TOP := 40
const LOADS := 3
const RED := Color("cf2a1c")
const DEEP := Color("7c1712")
const INK := Color("15120f")
const CREAM := Color("efe4c8")
const LOWEST: Array[Color] = [Color("8f7f5a"), Color("a8622f"), Color("7a2a26"), Color("2a1c33"), Color("0e1024")]

const WORKER := [
	"..YY..", ".YYYY.", "..NN..", ".BBBB.", "B.BB.B", "..kk..", ".k..k.", ".k..k.",
]
const WORKER_UP := [
	"..YY..", "BYYYYB", "B.NN.B", ".BBBB.", "..BB..", "..kk..", ".k..k.", "k....k",
]

class Chip:
	var rect: Rect2
	var motion: Vector2
	var turn := 0.0
	var spin := 0.0

var floors: Array[Vector2] = [] ## The middle and the width of each story, lowest first.
var loads := LOADS
var streak := 0
var is_falling := false
## The middle of the beam on the hook or in the air.
var beam_x := 120.0
var beam_wide := FIRST
var _beam_y := 0.0
var _drop := 0.0
var _swing := 0.0
var _rise := 0.0 # Dots the tower still has to sink on the screen.
var _wait := 0.0
var _cheer := 0.0
var _said := ""
var _towers: Array[Rect2] = []
var _stars: Array[Vector2] = []
var _chips: Array[Chip] = []
var _sparks: Array[Vector4] = []
var _worker: ImageTexture
var _worker_up: ImageTexture
var _built := 0 # Whole buildings.


func _setup() -> void:
	size = Vector2i(240, 320)
	title = "HIGH IRON"
	controls = ["SPACE  LET THE BEAM GO"]
	ink = Color("ff5a40")
	paper = INK
	par = 51200
	_worker = PixelArt.texture(WORKER)
	_worker_up = PixelArt.texture(WORKER_UP)
	var random := RandomNumberGenerator.new()
	random.seed = 1984
	var x := -6.0
	while x < size.x:
		var wide := random.randf_range(16, 34)
		_towers.append(Rect2(x, random.randf_range(40, 150), wide, 0))
		x += wide + random.randf_range(0, 5)
	for i: int in 50:
		_stars.append(Vector2(random.randf() * size.x, random.randf() * size.y))


## The scores the regulars left. TKO holds the record here.
func table() -> Array:
	var result := super()
	for row: Array in result:
		if row[0] != "YOU" and int(row[1]) == par:
			row[0] = "TKO"
	return result


func _start() -> void:
	floors = [Vector2(120, FIRST)]
	loads = LOADS
	streak = 0
	_built = 0
	_rise = 0.0
	_swing = randf() * TAU
	_chips.clear()
	_sparks.clear()
	_said = ""
	_next_beam()


func height() -> int:
	return floors.size() - 1


func _next_beam() -> void:
	is_falling = false
	beam_wide = floors[-1].y
	_beam_y = HOOK_Y
	_drop = 0.0
	_wait = 0.25


func _tick() -> void:
	_wait = maxf(_wait - TICK, 0.0)
	_cheer = maxf(_cheer - TICK, 0.0)
	_rise = maxf(_rise - maxf(_rise * 0.12, 0.3), 0.0)
	for chip: Chip in _chips:
		chip.motion.y += GRAVITY
		chip.rect.position += chip.motion
		chip.turn += chip.spin
	_chips = _chips.filter(func(chip: Chip) -> bool: return chip.rect.position.y < size.y + 40)
	for i: int in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[i]
		_sparks[i] = Vector4(spark.x + spark.z, spark.y + spark.w, spark.z, spark.w + 0.12)
		if spark.y > size.y:
			_sparks.remove_at(i)
	if is_falling:
		_drop += GRAVITY
		_beam_y += _drop
		if _beam_y >= STANDS - _rise - STORY:
			_land()
		return
	_swing += (0.021 + 0.0007 * height() + 0.008 * _built)
	var reach := minf(78.0, 46.0 + height() * 2.0)
	beam_x = 120.0 + sin(_swing) * reach + sin(_swing * 0.37) * minf(height() * 0.8, 14.0)
	if fire_tapped and _wait == 0.0:
		is_falling = true
		sound(ArcadeSound.tone(620, 240, 0.28, ArcadeSound.Wave.TRIANGLE, 0.4))


func _land() -> void:
	var under := floors[-1]
	var off := beam_x - under.x
	var held := minf(beam_x + beam_wide / 2.0, under.x + under.y / 2.0) - maxf(beam_x - beam_wide / 2.0, under.x - under.y / 2.0)
	if held <= 3.0:
		_lose(off)
		return
	if absf(off) <= TRUE_BY:
		streak += 1
		var wide := beam_wide
		if streak % 3 == 0:
			wide = minf(wide + GROWS * 2.0, FIRST)
		floors.append(Vector2(under.x, wide))
		score += 100 * height() + 50 * mini(streak, 10)
		_cheer = 0.7
		_said = "STRAIGHT" if streak == 1 else "STRAIGHT X%d" % streak
		sound(ArcadeSound.tune([[523 * pow(1.06, mini(streak, 12)), 523 * pow(1.06, mini(streak, 12)), 0.06], [784 * pow(1.06, mini(streak, 12)), 784 * pow(1.06, mini(streak, 12)), 0.12]], ArcadeSound.Wave.SQUARE, 0.35))
		for side: float in [-1.0, 1.0]:
			_spark(Vector2(under.x + side * wide / 2.0, _top()), 5)
	else:
		streak = 0
		var side := signf(off)
		var cut := beam_wide - held
		floors.append(Vector2(under.x + off / 2.0, held))
		score += 100 * height()
		var chip := Chip.new()
		chip.rect = Rect2(beam_x + side * beam_wide / 2.0 - (cut if side > 0 else 0.0), _top() - STORY + 4.0, cut, STORY - 6.0)
		chip.motion = Vector2(side * 0.9, -0.6)
		chip.spin = side * 0.05
		_chips.append(chip)
		_spark(Vector2(under.x + side * under.y / 2.0, _top()), 3)
		sound(ArcadeSound.tone(170, 90, 0.12, ArcadeSound.Wave.NOISE, 0.6))
	_rise += STORY
	if height() == TOP:
		_top_out()
		return
	_next_beam()


## Nothing under it: the whole beam goes down to the street.
func _lose(off: float) -> void:
	var chip := Chip.new()
	chip.rect = Rect2(beam_x - beam_wide / 2.0, _beam_y, beam_wide, STORY - 6.0)
	chip.motion = Vector2(signf(off) * 0.4, _drop * 0.6)
	chip.spin = signf(off) * 0.02
	_chips.append(chip)
	loads -= 1
	streak = 0
	sound(ArcadeSound.tone(300, 60, 0.5, ArcadeSound.Wave.SAW, 0.4))
	if loads <= 0:
		finish_game()
		return
	_next_beam()


func _top_out() -> void:
	score += 10000
	_built += 1
	_said = "TOPPED OUT"
	_cheer = 2.5
	loads = mini(loads + 1, LOADS)
	floors = [Vector2(120, FIRST)]
	_rise = 0.0
	_next_beam()
	_wait = 1.0
	sound(ArcadeSound.tune([[523, 523, 0.12], [659, 659, 0.12], [784, 784, 0.12], [1046, 1046, 0.4]], ArcadeSound.Wave.SQUARE, 0.4))


func _top() -> float:
	return STANDS - _rise


func _spark(at: Vector2, count: int) -> void:
	for i: int in count:
		_sparks.append(Vector4(at.x, at.y, randf_range(-1.4, 1.4), randf_range(-2.2, -0.6)))


# --- Drawing


func _paint() -> void:
	_paint_sky(height())
	var top := _top() if not is_falling else STANDS - _rise
	for i: int in range(floors.size() - 1, -1, -1):
		var y := top + (floors.size() - 1 - i) * STORY
		if y > size.y:
			break
		_paint_story(floors[i], y, i)
	if state == State.PLAYING:
		_paint_crane()
	for chip: Chip in _chips:
		draw_set_transform(chip.rect.get_center(), chip.turn)
		_paint_beam(Rect2(-chip.rect.size / 2.0, chip.rect.size))
	draw_set_transform(Vector2.ZERO)
	for spark: Vector4 in _sparks:
		draw_rect(Rect2(spark.x, spark.y, 2, 2), Color("ffd27a"))
	text(str(score), Vector2(8, 6), CREAM, 2.0)
	text("STORY %d" % height(), Vector2(size.x - 8, 6), CREAM, 1.0, 1.0)
	text("BEST %d" % maxi(table()[0][1], score), Vector2(8, size.y - 12), CREAM)
	for i: int in loads:
		draw_rect(Rect2(size.x - 20 - i * 15, 18, 12, 4), RED)
	if _cheer > 0.0:
		text(_said, Vector2(120, 100), Color("ffd27a"), 2.0 if _said.length() < 12 else 1.0, 0.5)


## The street sinks as the tower grows, and the evening goes on.
func _paint_sky(stories: int) -> void:
	var late := clampf(stories / float(TOP), 0.0, 1.0)
	var bands := 16
	for i: int in bands:
		var place := clampf(late * 3.2 + (1.0 - float(i) / bands) * 1.2 - 0.3, 0.0, LOWEST.size() - 1.001)
		var color := LOWEST[int(place)].lerp(LOWEST[int(place) + 1], fmod(place, 1.0))
		draw_rect(Rect2(0, i * 20, size.x, 20), color.darkened(0.25))
	for i: int in _stars.size():
		if late > 0.45 + 0.01 * i:
			draw_rect(Rect2(_stars[i], Vector2.ONE), CREAM)
	var sunk := stories * STORY * 0.32 - _rise * 0.32
	draw_circle(Vector2(172, 150 + sunk * 0.9), 44, Color("c4331f"))
	for tower: Rect2 in _towers:
		var y := 170.0 + tower.position.y * 0.6 + sunk
		if y > size.y:
			continue
		draw_rect(Rect2(tower.position.x, y, tower.size.x, size.y - y), INK)
		for row: int in range(int(y) + 6, size.y, 9):
			for column: int in range(3, int(tower.size.x) - 3, 5):
				if (row / 9 * 7 + column * 3 + int(tower.position.x)) % 5 < 2:
					draw_rect(Rect2(tower.position.x + column, row, 2, 3), Color("8a7440"))


func _paint_story(story: Vector2, y: float, index: int) -> void:
	var left := roundf(story.x - story.y / 2.0)
	var wide := roundf(story.y)
	var is_new := index >= floors.size() - 3
	if not is_new: # Lower stories have their walls.
		draw_rect(Rect2(left + 2, y + 5, wide - 4, STORY - 5), Color("3a332a"))
		for x: int in range(int(left) + 6, int(left + wide) - 7, 9):
			draw_rect(Rect2(x, y + 8, 5, 7), Color("e8b95a") if (x * 7 + index * 13) % 5 < 2 else Color("201c18"))
	for i: int in 3: # Columns.
		draw_rect(Rect2(left + 2 + (wide - 7) * i / 2.0, y + 5, 3, STORY - 5), DEEP)
	_paint_beam(Rect2(left, y, wide, 6))
	if index == floors.size() - 1 and index > 0 and wide > 14:
		draw_texture(_worker_up if _cheer > 0.0 else _worker, Vector2(left + 4 + fmod(index * 37.0, maxf(wide - 14.0, 1.0)), y - 8))


func _paint_beam(rect: Rect2) -> void:
	draw_rect(rect, RED)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1.0), Vector2(rect.size.x, 1)), DEEP)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), Color("f0705c"))
	for x: int in range(3, int(rect.size.x) - 1, 6):
		draw_rect(Rect2(rect.position + Vector2(x, rect.size.y / 2.0 - 0.5), Vector2.ONE), INK)


func _paint_crane() -> void:
	draw_rect(Rect2(0, 30, size.x, 3), INK)
	draw_rect(Rect2(0, 38, size.x, 2), INK)
	for x: int in range(-4, size.x, 12):
		draw_line(Vector2(x, 32), Vector2(x + 6, 39), INK, 1.0)
		draw_line(Vector2(x + 6, 39), Vector2(x + 12, 32), INK, 1.0)
	var hook := beam_x if not is_falling else 120.0 + sin(_swing) * 60.0
	draw_rect(Rect2(roundf(hook) - 6, 28, 12, 13), CREAM)
	draw_line(Vector2(hook, 40), Vector2(hook, HOOK_Y - 12), CREAM, 1.0)
	draw_rect(Rect2(roundf(hook) - 2, HOOK_Y - 13, 4, 4), CREAM)
	var rect := Rect2(roundf(beam_x - beam_wide / 2.0), _beam_y, roundf(beam_wide), 6)
	if not is_falling:
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(hook, HOOK_Y - 10), Vector2(beam_x + side * beam_wide * 0.36, _beam_y), CREAM, 1.0)
	_paint_beam(rect)


func _paint_title() -> void:
	_paint_sky(16)
	for i: int in 9:
		_paint_beam(Rect2(16 + i * 3, 286 - i * STORY, 74 - i * 6, 6))
		for side: int in 2:
			draw_rect(Rect2(19 + i * 3 + side * (65 - i * 6), 292 - i * STORY, 3, STORY - 6), DEEP)
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0, 0, 0, 0.45))
