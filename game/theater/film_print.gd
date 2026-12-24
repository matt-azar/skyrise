class_name FilmPrint
extends Control
## The picture on a strip of film: a countdown, then clips from the films in
## art/films or a feature from the save folder, then the end. It draws in 400 by 300 dots, for the big screen, the
## cutting bench and the foley room alike.

signal ended

const SIZE := Vector2(400, 300)
const LEADER := 9.0 # Seconds of countdown.
const CARD := 3.5
const LIVE := "unlabeled"

static var _films: Dictionary = {}

## What to show, in order. Each is {film, from, to} in seconds.
var clips: Array[Dictionary] = []
## Seconds since the start of the countdown.
var at := 0.0
var running := false
var with_leader := true
## Title cards before and after, for a film the player cut.
var card := ""
## Takes the place of the film's own picture when set.
var live: Texture2D
## How long the live picture lasts, or 0 for ever, and what to call with the second it has reached.
var live_seconds := 0.0
var live_show: Callable

var _player: VideoStreamPlayer
var _loaded := ""
var _clip := -1
var _over := false


static func films() -> Dictionary:
	if _films.is_empty():
		_films = Building.read_json("res://data/theater/films.json").films
	return _films


## The films that come with the game, for the cutting bench. The features have no
## stills and may not be on this computer.
static func short_films() -> Array[String]:
	var result: Array[String] = []
	for id: String in films():
		if not Feature.is_feature(id):
			result.append(id)
	return result


static func whole(film: String) -> Array[Dictionary]:
	return [{"film": film, "from": 0.0, "to": float(films()[film].seconds)}]


func _init() -> void:
	size = SIZE
	_player = VideoStreamPlayer.new()
	_player.expand = true
	_player.size = SIZE
	_player.visible = false
	add_child(_player)


func load_clips(new_clips: Array[Dictionary], start := 0.0) -> void:
	clips = new_clips
	at = start
	_clip = -1
	_over = false
	_player.stop()
	queue_redraw()


## Winds the film to a time, running or not.
func seek(to: float) -> void:
	at = clampf(to, 0.0, maxf(length() - 0.5, 0.0))
	_clip = -1
	_over = false
	queue_redraw()


## Sends the sound of a feature to a bus. The other films are silent.
func set_bus(bus: StringName) -> void:
	_player.bus = bus


func has_sound() -> bool:
	return not clips.is_empty() and Feature.is_feature(clips[0].film)


func length() -> float:
	var total := _lead() + (live_seconds if live != null else 0.0)
	for clip: Dictionary in clips:
		total += clip.to - clip.from
	return total + (CARD if not card.is_empty() else 0.0)


## How bright the picture is now, from 0 to 1.
func light() -> float:
	if live != null and at > _lead() and (live_seconds <= 0.0 or at < length()):
		return 0.35
	var found := _find()
	if found.is_empty():
		return 0.3 if at < length() else 1.0
	var glow: String = films()[found.film].light
	var step := clampi(int(found.second * 2.0), 0, glow.length() - 1)
	return int(glow[step]) / 9.0


func rewind() -> void:
	load_clips(clips)


func _lead() -> float:
	return (LEADER if with_leader else 0.0) + (CARD if not card.is_empty() else 0.0)


## The clip under the gate: {index, film, second}, or empty between them.
func _find() -> Dictionary:
	var left := at - _lead()
	if left < 0.0 or live != null:
		return {}
	for i: int in clips.size():
		var long: float = clips[i].to - clips[i].from
		if left < long:
			return {"index": i, "film": clips[i].film, "second": clips[i].from + left}
		left -= long
	return {}


func _process(delta: float) -> void:
	_player.paused = not running
	if not running or not is_visible_in_tree():
		return
	if _clip >= 0 and has_sound() and _player.is_playing() and at >= _lead() and _player.stream_position > 0.0:
		at = maxf(at, _lead() + _player.stream_position - float(clips[_clip].from)) # Its sound keeps the time.
	else:
		at += delta
	var found := _find()
	if not found.is_empty() and found.index != _clip:
		_clip = found.index
		_open(found.film, found.second)
	elif not found.is_empty() and absf(_player.stream_position - found.second) > 0.6:
		_player.stream_position = found.second
	if live != null and at > _lead() and live_show.is_valid():
		live_show.call(minf(at - _lead(), live_seconds))
	if at >= length() and (live == null or live_seconds > 0.0) and not _over:
		_over = true
		ended.emit()
	queue_redraw()


func _open(film: String, second: float) -> void:
	if _loaded != film:
		_loaded = film
		if not Feature.is_feature(film):
			_player.stream = load("res://art/films/%s.ogv" % film)
		elif Feature.is_here(film):
			var reel := VideoStreamTheora.new()
			reel.file = Feature.path(film)
			_player.stream = reel
		else:
			_player.stream = null
			_loaded = ""
	_player.volume = 1.0 if Feature.is_feature(film) else 0.0
	if _player.stream == null:
		return
	_player.play()
	if second > 0.1:
		_player.stream_position = second


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color.BLACK)
	var lead := _lead()
	if at < LEADER and with_leader:
		_draw_leader()
	elif at < lead:
		_draw_card(card)
	elif live != null and (live_seconds <= 0.0 or at < lead + live_seconds):
		draw_texture_rect(live, Rect2(Vector2.ZERO, SIZE), false)
	elif at < length() - (CARD if not card.is_empty() else 0.0):
		var picture := _player.get_video_texture()
		if picture != null and _clip >= 0:
			draw_texture_rect(picture, Rect2(Vector2.ZERO, SIZE), false)
	elif at < length():
		_draw_card("The End")
	else:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color.WHITE) # Bare light.


func _draw_leader() -> void:
	var middle := SIZE / 2.0
	var count := 9 - int(at)
	var turn := fmod(at, 1.0)
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.62, 0.62, 0.6))
	var swept := PackedVector2Array([middle])
	for i: int in 33:
		var angle := -PI / 2.0 + TAU * turn * i / 32.0
		swept.append(middle + Vector2(cos(angle), sin(angle)) * 260.0)
	if turn > 0.02:
		draw_colored_polygon(swept, Color(0.45, 0.45, 0.44))
	var ink := Color(0.08, 0.08, 0.08)
	draw_line(Vector2(0, middle.y), Vector2(SIZE.x, middle.y), ink, 1.5)
	draw_line(Vector2(middle.x, 0), Vector2(middle.x, SIZE.y), ink, 1.5)
	for radius: float in [112.0, 124.0]:
		draw_arc(middle, radius, 0, TAU, 64, Color(0.95, 0.95, 0.95), 3.0)
	if count > 2:
		_write(str(count), 150, Vector2(middle.x, middle.y + 54), ink, "sign")


func _draw_card(text: String) -> void:
	draw_rect(Rect2(14, 14, SIZE.x - 28, SIZE.y - 28), Color(0.75, 0.75, 0.72), false, 2.0)
	draw_rect(Rect2(20, 20, SIZE.x - 40, SIZE.y - 40), Color(0.5, 0.5, 0.48), false, 1.0)
	var lines := text.split("\n")
	for i: int in lines.size():
		_write(lines[i], 34, Vector2(SIZE.x / 2.0, SIZE.y / 2.0 + 12 + (i - (lines.size() - 1) / 2.0) * 44), Color(0.92, 0.92, 0.88), "deco")


func _write(text: String, font_size: int, at_place: Vector2, color: Color, font_id: String) -> void:
	var font := Lettering.font(font_id)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at_place - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
