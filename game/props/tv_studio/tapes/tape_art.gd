class_name TapeArt
extends Control
## Base for flat pictures drawn by code at 480 by 270: tapes, satellite feeds and
## station cards. They only redraw while a screen shows them.

const NAVY := Color("#14213d")
const ORANGE := Color("#e07a2c")
const MUSTARD := Color("#c79a3a")
const TEAL := Color("#2f6f73")
const CREAM := Color("#f3ead3")
const INK := Color("#0b0d14")
const DUSK: Array[Color] = [Color("#1a2446"), Color("#4a3a5e"), Color("#b0604a"), Color("#e8a050")]
const FRAME := Rect2(0, 0, 480, 270)
const PER_SECOND := 30.0

static var _grain: ImageTexture

var clock := 0.0
var _wait := 0.0


func _enter_tree() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # For the grain.


func _process(delta: float) -> void:
	clock += delta
	_wait -= delta
	if _wait <= 0.0 and is_watched():
		_wait = 1.0 / PER_SECOND
		queue_redraw()


## True while some screen in view is showing this.
func is_watched() -> bool:
	var view := get_viewport() as SubViewport
	return view != null and view.render_target_update_mode != SubViewport.UPDATE_DISABLED


func fill(color: Color) -> void:
	draw_rect(FRAME, color)


func words(text: String, at: Vector2, size: int, color := CREAM, font := "bold", align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var from := at if align == HORIZONTAL_ALIGNMENT_LEFT else at - Vector2(240, 0)
	draw_string(Lettering.font(font), from, text, align, 480, size, color)


## A line of speech along the bottom, as on an old print.
func subtitle(text: String) -> void:
	for shift: Vector2 in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		words(text, Vector2(240, 252) + shift, 17, INK, "sign")
	words(text, Vector2(240, 252), 17, Color("#f4ecc0"), "sign")


## A top-to-bottom blend through several colors.
func blend(area: Rect2, colors: Array[Color]) -> void:
	var step := area.size.y / (colors.size() - 1)
	for i: int in colors.size() - 1:
		var top := area.position.y + step * i
		draw_polygon(
				[Vector2(area.position.x, top), Vector2(area.end.x, top), Vector2(area.end.x, top + step), Vector2(area.position.x, top + step)],
				[colors[i], colors[i], colors[i + 1], colors[i + 1]])


## The station's star, sunk behind a line `down` of the way.
func star(at: Vector2, radius: float, down: float, behind := NAVY) -> void:
	draw_circle(at + Vector2(0, down * radius * 2.0 - radius), radius, ORANGE)
	draw_rect(Rect2(at.x - radius * 1.8, at.y, radius * 3.6, radius * 2.2), behind)
	draw_line(at - Vector2(radius * 2.2, 0), at + Vector2(radius * 2.2, 0), CREAM, 2.5)


func stripes(top: float, height := 6.0) -> void:
	for i: int in 3:
		draw_rect(Rect2(0, top + i * height * 1.5, 480, height), [ORANGE, MUSTARD, TEAL][i])


## Rooftops with a few lit windows. The same `seed_value` gives the same city.
func skyline(base: float, tallest: float, color: Color, seed_value: int, lit := 0.12, glow := Color("#f0c070")) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	var x := -6.0
	while x < 480.0:
		var wide := dice.randf_range(16, 40)
		var high := tallest * pow(dice.randf(), 1.6) * 0.8 + tallest * 0.2
		draw_rect(Rect2(x, base - high, wide + 1.0, high + 1.0), color)
		if dice.randf() < 0.25:
			draw_rect(Rect2(x + wide * 0.45, base - high - 14, 2, 14), color)
		for row: int in int(high / 9.0):
			for column: int in int(wide / 7.0):
				if dice.randf() < lit:
					draw_rect(Rect2(x + 4 + column * 7, base - high + 5 + row * 9, 3, 4), glow)
		x += wide


## Snow over the picture. 1 hides it completely.
func snow(amount: float, area := FRAME) -> void:
	if amount <= 0.0:
		return
	if _grain == null:
		var data := PackedByteArray()
		data.resize(256 * 256)
		for i: int in data.size():
			data[i] = randi() % 256
		_grain = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_L8, data))
	draw_rect(area, Color(0.06, 0.06, 0.07, clampf(amount * 1.15, 0.0, 1.0)))
	var shift := Vector2(randi() % 256, randi() % 256)
	draw_texture_rect_region(_grain, area, Rect2(shift, area.size * 0.7), Color(0.9, 0.93, 1.0, clampf(amount, 0.0, 1.0) * 0.62))
	var bar := fposmod(clock * 60.0, 330.0) - 40.0
	draw_rect(Rect2(0, bar, 480, 26).intersection(area), Color(1, 1, 1, 0.05 * amount))


## A clock face. Vesper's clocks all say 5:59.
func dial(at: Vector2, radius: float, hour := 5, minute := 59.0, face := CREAM, ink := INK) -> void:
	draw_circle(at, radius, face)
	draw_arc(at, radius, 0, TAU, 48, ink, maxf(radius * 0.08, 1.0))
	for i: int in 12:
		var way := Vector2.UP.rotated(TAU * i / 12.0)
		draw_line(at + way * radius * 0.78, at + way * radius * 0.9, ink, maxf(radius * 0.05, 1.0))
	draw_line(at, at + Vector2.UP.rotated(TAU * (hour + minute / 60.0) / 12.0) * radius * 0.5, ink, maxf(radius * 0.09, 1.5))
	draw_line(at, at + Vector2.UP.rotated(TAU * minute / 60.0) * radius * 0.74, ink, maxf(radius * 0.06, 1.0))
