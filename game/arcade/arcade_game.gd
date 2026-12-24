class_name ArcadeGame
extends Node2D
## Base for every game in the arcade: the title page, high scores, controls and
## one steady clock. A game overrides `_setup`, `_start`, `_tick` and `_paint`.
##
## Drawing uses the game's own dots: (0, 0) is top left and `size` is bottom
## right. `detail` draws each dot finer, for games made of lines.

signal scores_changed(scores: Array)
signal sounded(stream: AudioStream)

enum State {TITLE, PLAYING, OVER}

const TICK := 1.0 / 60.0
const KEPT := 5
const OVER_SECONDS := 1.5
## The players whose scores are already on the machines.
const HOUSE: Array[String] = ["DEB", "RAY", "MJT", "ANN", "KAZ", "LOU", "SAL"]

var size := Vector2i(320, 240)
var detail := 1
var title := "UNTITLED"
var controls: PackedStringArray = []
var credit := ""
var ink := Color("ffe16b")
var paper := Color("0b0a16")
## What the stranger scored. 0 leaves the machine without scores.
var par := 10000

var state := State.TITLE
var score := 0
## The player's own best scores, highest first.
var scores: Array = []
## True while somebody stands at the machine.
var active := false
## Seconds since the state last changed.
var clock := 0.0

## Which way the player pushes. Down is +y, as on the screen.
var stick := Vector2.ZERO
## Left and right on their own, for machines with a button on each side.
var left_held := false
var right_held := false
var fire := false
var fire_tapped := false
var extra_tapped := false
## How fast an engine turns, for the sound under the game. 0 is silent.
var engine := 0.0

var _armed := false
var _extra := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_setup()


## Set the size, title, controls and colors here.
func _setup() -> void:
	pass


## A new game begins.
func _start() -> void:
	pass


## One sixtieth of a second of play.
func _tick() -> void:
	pass


func _paint() -> void:
	pass


## Decoration behind the words on the title page.
func _paint_title() -> void:
	pass


func _physics_process(_delta: float) -> void:
	if not active:
		return
	_read_controls()
	step()
	queue_redraw()


## Runs one tick with whatever the controls say. Tests call this directly.
func step() -> void:
	clock += TICK
	match state:
		State.TITLE:
			if fire_tapped:
				begin()
		State.PLAYING:
			_tick()
		State.OVER:
			if clock > OVER_SECONDS and fire_tapped:
				_enter(State.TITLE)


func begin() -> void:
	score = 0
	_enter(State.PLAYING)
	_start()


func finish_game() -> void:
	if state != State.PLAYING:
		return
	_enter(State.OVER)
	bank_score()


## Writes the score down. A game left unfinished counts too.
func bank_score() -> void:
	if score <= 0 or par == 0:
		return
	scores.append(score)
	scores.sort()
	scores.reverse()
	scores.resize(mini(scores.size(), KEPT))
	scores_changed.emit(scores)


## Everyone's best, as [name, score] pairs.
func table() -> Array:
	var result := []
	for i: int in 3:
		result.append([HOUSE[(title.length() + i) % HOUSE.size()], par * (3 - i) / 3 / 10 * 10])
	for mine: int in scores:
		result.append(["YOU", mine])
	result.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return result.slice(0, KEPT)


## The player walked up or away. The fire button has to be let go first, so the
## press that picked the machine does not also start it.
func set_active(now: bool) -> void:
	active = now
	_armed = false
	stick = Vector2.ZERO
	left_held = false
	right_held = false
	fire = false
	fire_tapped = false
	extra_tapped = false
	queue_redraw()


func sound(stream: AudioStream) -> void:
	sounded.emit(stream)


func text(words: String, at: Vector2, color := Color.WHITE, scale_by := 1.0, align := 0.0) -> void:
	PixelFont.draw(self, words, at, color, scale_by, align)


func _read_controls() -> void:
	stick = Input.get_vector(&"left", &"right", &"forward", &"back")
	left_held = Input.is_action_pressed(&"left")
	right_held = Input.is_action_pressed(&"right")
	var pressed := Input.is_action_pressed(&"fire")
	_armed = _armed or not pressed
	pressed = pressed and _armed
	fire_tapped = pressed and not fire
	fire = pressed
	var pressed_extra := Input.is_action_pressed(&"extra")
	extra_tapped = pressed_extra and not _extra
	_extra = pressed_extra


func _enter(new_state: State) -> void:
	state = new_state
	clock = 0.0
	engine = 0.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), paper)
	match state:
		State.TITLE:
			_draw_title()
		State.PLAYING:
			_paint()
		State.OVER:
			_paint()
			_draw_over()


func _draw_title() -> void:
	_paint_title()
	var middle := size.x / 2.0
	var unit := size.x / 160.0 # Keeps words readable on finer screens.
	var small := maxf(roundf(unit * 0.6), 1.0)
	var big := maxf(floorf(size.x * 0.9 / PixelFont.width(title)), 1.0)
	if not credit.is_empty():
		big = minf(big, 4.0)
	var y := size.y * 0.13
	text(title, Vector2(middle + big, y + big), Color(0, 0, 0, 0.6), big, 0.5)
	text(title, Vector2(middle, y), ink, big, 0.5)
	y += big * 7 + small * 10
	if not credit.is_empty():
		for line: String in credit.split("\n"):
			text(line, Vector2(middle, y), Color("a9b0c0"), small, 0.5)
			y += small * 11
	y = maxf(y + small * 6, size.y * 0.38)
	if par > 0:
		text("HIGH SCORES", Vector2(middle, y), Color("ff6fd0"), small, 0.5)
		y += small * 14
		for entry: Array in table():
			var color := Color.WHITE if entry[0] == "YOU" else Color("a9b0c0")
			text(entry[0], Vector2(middle - 45 * small, y), color, small)
			text(str(entry[1]), Vector2(middle + 45 * small, y), color, small, 1.0)
			y += small * 11
	y = size.y - small * (controls.size() * 11 + 26)
	if not active or fmod(clock, 1.0) < 0.6:
		text("PRESS SPACE", Vector2(middle, y), ink, small, 0.5)
	y += small * 16
	for line: String in controls:
		text(line, Vector2(middle, y), Color("8f9bb8"), small, 0.5)
		y += small * 11


func _draw_over() -> void:
	var unit := maxf(roundf(size.x / 160.0), 1.0)
	var middle := Vector2(size) / 2.0
	draw_rect(Rect2(0, middle.y - 22 * unit, size.x, 44 * unit), Color(0, 0, 0, 0.75))
	text("GAME OVER", middle + Vector2(0, -14 * unit), ink, unit * 1.0 if unit < 2 else unit, 0.5)
	if par > 0:
		var best: bool = scores.size() > 0 and score == scores[0] and score > 0
		text("%s %d" % ["YOUR BEST" if best else "SCORE", score], middle + Vector2(0, 4 * unit),
				Color.WHITE, unit, 0.5)
