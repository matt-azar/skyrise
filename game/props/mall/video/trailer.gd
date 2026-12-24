extends Node2D
## What is on a tape, drawn as it plays: a warning, the studio, a few scenes
## and the title. `at` is the place on the tape in seconds, so it can be wound
## either way. The old films play from their own files instead.

const Art := preload("res://game/props/mall/video/art.gd")
const Tapes := preload("res://game/props/mall/video/tapes.gd")
const SIZE := Vector2(480, 360)
const LENGTH := 36.0
const SHOT := 4.0
const SHOTS_FROM := 7.5
const TITLE_FROM := 27.5
const END_FROM := 32.0
const PLACES: Dictionary[String, Array] = {
	"horror": ["corridor", "forest", "castle", "tower"], "scifi": ["space", "moon", "city", "ice"],
	"romance": ["meadow", "sea", "canal", "kitchen"], "action": ["road", "city", "desert", "corridor"],
	"comedy": ["kitchen", "office", "road", "island"], "family": ["meadow", "under", "clouds", "space"],
	"fitness": ["gym", "disco", "road", "clouds"], "training": ["office", "corridor", "kitchen", "office"],
}
const PRAISE: Dictionary[String, Array] = {
	"horror": ["\"I had to sit down.\"", "\"I slept with the store on.\"", "\"Nobody screamed. That was worse.\""],
	"scifi": ["\"It takes place in the future.\"", "\"The buttons all light up.\"", "\"My eyes were open throughout.\""],
	"romance": ["\"I called my sister.\"", "\"There was one kiss. It was fine.\"", "\"Bring soup.\""],
	"action": ["\"So many doors kicked.\"", "\"The car is very good in it.\"", "\"I stood up twice.\""],
	"comedy": ["\"I breathed out through my nose.\"", "\"My uncle is in it.\"", "\"Pants, at last.\""],
	"family": ["\"The children sat still. Too still.\"", "\"Again. Again. Again.\"", "\"I also cried.\""],
	"fitness": ["\"My knees have questions.\"", "\"I watched it lying down.\"", "\"Denise is right.\""],
	"training": ["\"Required.\"", "\"Section four was my favorite.\"", "\"I am certified now.\""],
}

enum Mode {EMPTY, PLAYING, PAUSED, FORWARD, BACK, LIVE}

var tape: Dictionary = {}
var at := 0.0
var mode := Mode.EMPTY
var length := LENGTH
## Seconds of tape for each second of winding.
var winding := 9.0
## The picture on the tape that is not a film.
var live: Texture2D

var _film: VideoStreamPlayer
var _clock := 0.0
var _shots: Array[String] = []
var _seed := 0


func _ready() -> void:
	_film = VideoStreamPlayer.new()
	_film.size = SIZE
	_film.expand = true
	_film.volume = 0.0
	_film.visible = false
	_film.show_behind_parent = true
	add_child(_film)


func load_tape(about: Dictionary, from: float) -> void:
	tape = about
	_film.stop()
	_film.stream = null
	_film.hide()
	length = LENGTH
	mode = Mode.PAUSED
	_seed = String(about.id).hash()
	_shots.clear()
	if about.has("film"):
		length = float((Building.read_json("res://data/theater/films.json").films[about.film] as Dictionary).seconds)
		if DisplayServer.get_name() != "headless":
			_film.stream = load("res://art/films/%s.ogv" % about.film) as VideoStream
			_film.show()
	elif about.id != "tuesday":
		_shots.append(String(about.scene))
		var pool: Array = PLACES[about.section]
		for i: int in 4:
			_shots.append(pool[(_seed + i) % pool.size()])
	at = minf(from, length)
	if from >= LENGTH: # Brought back as it ended.
		at = length


func eject() -> void:
	_film.stop()
	_film.stream = null
	_film.hide()
	tape = {}
	mode = Mode.EMPTY
	queue_redraw()


func play(now: Mode) -> void:
	mode = now if not tape.is_empty() else Mode.EMPTY
	if _film.stream == null:
		return
	if now == Mode.PLAYING and at < length:
		if not _film.is_playing():
			_film.play()
		_film.paused = false
		if at > 0.3:
			_film.stream_position = at
	elif _film.is_playing():
		_film.paused = true


## Moves the tape on. Called by the machine, as long as somebody can see it.
func run(delta: float) -> void:
	_clock += delta
	match mode:
		Mode.PLAYING:
			at = minf(at + delta, length)
		Mode.FORWARD:
			at = minf(at + delta * winding * length / LENGTH, length)
		Mode.BACK:
			at = maxf(at - delta * winding * length / LENGTH, 0.0)
	queue_redraw()


func _draw() -> void:
	var a := Rect2(Vector2.ZERO, SIZE)
	match mode:
		Mode.EMPTY:
			draw_rect(a, Color("1230b8"))
			_osd("VIDEO 1", Vector2(24, 44))
			if fmod(_clock, 1.2) < 0.7:
				Art.write(self, "INSERT TAPE", "terminal", 44, a.get_center(), Color.WHITE)
			return
		Mode.LIVE:
			if live != null:
				draw_texture_rect(live, a, false, Color(0.75, 0.85, 0.8))
			var now := Time.get_time_dict_from_system()
			_osd("TUESDAY  %02d:%02d:%02d" % [now.hour, now.minute, now.second], Vector2(24, 340))
			_osd("CAM 4", Vector2(390, 40))
			_noise(a, 5, 0.12)
			return
	if at >= length - 0.01 and mode != Mode.BACK:
		draw_rect(a, Color("101014"))
		Art.write(self, "THE END", "deco", 58, Vector2(240, 130), Color("f8efdc"))
		Art.write(self, "Please rewind for the next person.", "serif", 26, Vector2(240, 200), Color("c8b8a0"))
		Art.write(self, "There may be a next person.", "serif", 20, Vector2(240, 236), Color("7a7068"))
	elif not tape.has("film"):
		_draw_trailer(a)
	elif _film.stream == null:
		draw_rect(a, Color.BLACK)
	if mode == Mode.FORWARD or mode == Mode.BACK:
		_noise(a, 26, 0.5)
		_osd(">> F.FWD" if mode == Mode.FORWARD else "<< REW", Vector2(24, 44))
	elif mode == Mode.PAUSED:
		_noise(Rect2(0, 250 + 20 * sin(_clock * 3.0), 480, 26), 12, 0.6)
		_osd("II PAUSE", Vector2(24, 44))
	elif fmod(at, 4000.0) < 2.2 and mode == Mode.PLAYING:
		_osd("> PLAY", Vector2(24, 44))
	var counter := int(at / length * 7200.0) if tape.has("film") else int(at / LENGTH * float(tape.get("minutes", 90)) * 60.0)
	_osd("%d:%02d:%02d" % [counter / 3600, counter / 60 % 60, counter % 60], Vector2(360, 44))


func _draw_trailer(a: Rect2) -> void:
	if not tape.has("look"): # Nothing on it. Not yet.
		draw_rect(a, Color("101014"))
		return
	var p := Art.look(tape.look)
	if at < 1.2:
		draw_rect(a, Color("1230b8"))
	elif at < 5.0:
		var warning: PackedStringArray = String(Tapes.data().warnings[_seed % (Tapes.data().warnings as Array).size()]).split("|")
		draw_rect(a, Color("0c2a6a"))
		Art.write(self, warning[0], "bold", 62, Vector2(240, 96), Color("f4ecd8"))
		Art.paragraph(self, warning[1], "sign_light", 27, Rect2(50, 150, 380, 180), Color("f4ecd8"))
	elif at < SHOTS_FROM:
		var t := (at - 5.0) / 2.5
		draw_rect(a, p[3])
		for i: int in 5:
			draw_arc(Vector2(240, 150), 92 - i * 16, t * (4 + i) + i, t * (4 + i) + i + 4.4, 32, p[4].lerp(p[2], i / 5.0), 9.0, true)
		Art.write(self, "THIRD FLOOR PICTURES", "sign", 32, Vector2(240, 290), Color(p[4], clampf(t * 3.0, 0, 1)), 400)
	elif at < TITLE_FROM:
		_draw_shot(a, p, int((at - SHOTS_FROM) / SHOT), fmod(at - SHOTS_FROM, SHOT))
	elif at < END_FROM:
		var t := at - TITLE_FROM
		Art.scene(self, _shots[0], a, p, at, Vector2(sin(at * 0.3), 0) * 2.0)
		Art.star(self, tape.star, Vector2(240, 235), 70 + t * 9, p, at)
		Art.shade(self, Rect2(0, 0, 480, 210), Color(p[3], 0.92), Color(p[3], 0.0))
		Art.headline(self, tape.title, tape.font, Rect2(30, 22, 420, 130), p[4], p[3], 2, 0.2)
		if t > 1.4:
			draw_rect(Rect2(0, 312, 480, 48), p[3])
			Art.write(self, "NOW ON A SHELF NEAR YOU", "sign", 26, Vector2(240, 336), p[4])
	else:
		draw_rect(a, Color.BLACK)
		Art.write(self, "This program was recorded", "typed", 24, Vector2(240, 160), Color("c8c0b0"))
		Art.write(self, "in front of nobody.", "typed", 24, Vector2(240, 196), Color("c8c0b0"))


func _draw_shot(a: Rect2, p: PackedColorArray, number: int, t: float) -> void:
	var s := Vector2(lerpf(-2.4, 2.4, t / SHOT), 0)
	var star: String = tape.star
	var sentences := String(tape.blurb).replace("? ", "?|").replace(". ", ".|").split("|")
	var line := ""
	match number:
		0: # The place, before anything is in it.
			Art.scene(self, _shots[0], a, p, at, s)
			line = sentences[0]
		1: # Something comes along.
			Art.scene(self, _shots[1], a, p, at, s)
			Art.star(self, star, Vector2(lerpf(-60, 300, minf(t / 2.6, 1.0)), 235), 62, p, at * 1.4)
			line = sentences[1] if sentences.size() > 1 else String(tape.tagline)
		2: # Too close.
			Art.scene(self, _shots[2], a, p, at, s)
			var shake := Vector2(sin(at * 31), cos(at * 27)) * (4.0 if tape.section in ["horror", "action"] else 1.0)
			Art.star(self, star, Vector2(240, 180) + shake, 120 + t * 26, p, at)
			line = sentences[2] if sentences.size() > 2 else ""
		3: # What people said about it.
			draw_rect(a, p[3])
			Art.star(self, star, Vector2(240, 95), 56, p, at)
			var praise: Array = PRAISE[tape.section]
			Art.paragraph(self, praise[_seed % praise.size()], "serif_bold", 34, Rect2(40, 178, 400, 110), p[4])
			Art.write(self, "- somebody who was here", "serif", 22, Vector2(240, 306), Color("d8ccb8"))
		_: # Everyone at once.
			Art.scene(self, _shots[3], a, p, at * 1.6, s)
			for i: int in 6:
				var x := fposmod(i * 0.19 + t * 0.12 * (1 + i % 2), 1.3) - 0.15
				Art.star(self, star, Vector2(x * 480, 130 + (i % 3) * 72), 34 + (i % 3) * 12, p, at * 1.5 + i)
			line = tape.tagline
	if t < 0.12:
		draw_rect(a, Color(1, 1, 1, 0.6 - t * 5.0))
	if not line.is_empty() and t > 0.5:
		draw_rect(Rect2(0, 290, 480, 70), Color(0.02, 0.01, 0.03, 0.72))
		Art.paragraph(self, line, "serif", 24, Rect2(24, 294, 432, 66), Color("fbf3df"))


func _osd(text: String, place: Vector2) -> void:
	var font := Lettering.font("terminal")
	draw_string(font, place + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.BLACK)
	draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("b8ffd0"))


func _noise(a: Rect2, lines: int, strength: float) -> void:
	for i: int in lines:
		var y := a.position.y + randf() * a.size.y
		draw_rect(Rect2(randf_range(-60, 200), y, randf_range(60, 420), randf_range(1, 5)), Color(1, 1, 1, randf() * strength))
