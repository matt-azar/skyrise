class_name LullBackTap
extends LullBackProp
## A hoofers' board: a small maple floor laid over the big one. Step up and dance, and
## Little Hatch, who is somewhere on the other side of the wall with a practice pad, plays
## four bars and leaves four. What the player dances comes back in his next four. Nobody
## counts anything. It runs on the band's beat when the band plays, and on its own when not.

const GROUP := &"lull_back_tap"
const HINT := "[A] Heel   [D] Toe   [W] Shuffle   [S] Stamp   [Space] Flap   [Q] Slide   [F] Break      [Esc]  Step off"
const LANDS := 0.04
## Each move: [sound, beats after the key, loudness from 0 to 1, foot].
const MOVES: Dictionary[StringName, Array] = {
	&"heel": [["heel", 0.0, 0.85, 0]],
	&"toe": [["toe", 0.0, 0.7, 1]],
	&"shuffle": [["brush", 0.0, 0.55, 1], ["toe", LullBackHatch.T, 0.7, 1]],
	&"stamp": [["stamp", 0.0, 1.0, 0]],
	&"flap": [["brush", 0.0, 0.5, 0], ["toe", 0.2, 0.9, 0]],
	&"slide": [["slide", 0.0, 0.8, 1]],
	&"break": [["stamp", 0.0, 1.0, 0], ["toe", LullBackHatch.S, 0.6, 1], ["heel", 1.0, 0.8, 1], ["toe", 1.0 + LullBackHatch.T, 0.6, 0], ["heel", 1.0 + LullBackHatch.S, 0.8, 0],
		["brush", 2.0, 0.6, 1], ["toe", 2.0 + LullBackHatch.T, 0.7, 1], ["heel", 2.0 + LullBackHatch.S, 0.8, 0], ["stamp", 3.0, 1.0, 1]],
}
const KEYS: Dictionary[StringName, StringName] = {&"left": &"heel", &"right": &"toe", &"forward": &"shuffle", &"back": &"stamp", &"fire": &"flap", &"extra": &"slide", Hands.USE: &"break"}
const SPEEDS: Array[float] = [112.0, 118.0, 126.0, 134.0, 144.0, 156.0]
const EYE := Vector3(0, 1.62, 0.42)

enum Turn { COUNT, HIS, MINE }

## Where Hatch sits, from the prop: past the wall, on the stage side.
@export var pad_at: Array = [-7.0, 0.9, 2.4]

var turn := Turn.COUNT
var trades := 0 # Answers danced, over all visits.
var level := 0
var his: Array = [] # What he played last.
var heard: Array = [] # [beat, force] danced in this turn.
var answer: Array = [] # The last answer, tidied.

var _station: PropStation
var _feet: Array[Node3D] = []
var _tilt: Array[float] = [0.0, 0.0]
var _hop: Array[float] = [0.0, 0.0]
var _reach: Array[float] = [0.0, 0.0]
var _beat := 0.0
var _ends := 0.0
var _shift := 0.0 # Between the band's beats and ours.
var _with_band := false
var _queue: Array = [] # [beat, Callable]
var _busy_until := -1.0
var _broke := false
var _dip := 0.0
var _voice: Voice
var _dice := RandomNumberGenerator.new()
var _said := ""
var _rounds := 0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_dice.seed = 1947
	_station = station("Dance", HINT, Vector3(1.9, 0.08, 1.3), Vector3(0, 0.05, 0), EYE, EYE + Vector3(0, -0.92, -1.0))
	_station.field_of_view = 74.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_pressed)
	for side: float in [-1.0, 1.0]:
		var foot := pivot(Vector3(side * 0.12, LANDS, -0.2))
		var shoe := part(LullBackShoes.shoe_mesh(), Vector3.ZERO, foot)
		shoe.scale.x = side
		shoe.rotation.y = -side * 0.16
		var leg := BowlingAssembly.new()
		leg.tube([Vector3(0, 0.1, 0.055), Vector3(0, 0.3, 0.09), Vector3(0, 0.62, 0.25), Vector3(-side * 0.02, 0.95, 0.52), Vector3(-side * 0.03, 1.0, 0.75)], 0.072, "#2c3049 r0.9", 16)
		leg.lathe([Vector2(0.071, 0.068), Vector2(0.073, 0.07), Vector2(0.072, 0.105), Vector2(0.069, 0.106)], Vector3(0, 0, 0.055), "#232740 r0.9", Vector3(8, 0, 0), 16)
		put(leg, foot)
		foot.hide()
		_feet.append(foot)
	_voice = Voice.add_to(self, _pad(), 3.0)
	_voice.earshot = 30.0
	set_process(false)


func _pad() -> Vector3:
	return Vector3(float(pad_at[0]), float(pad_at[1]), float(pad_at[2]))


func dancing() -> bool:
	return _station.in_use()


func speed() -> float:
	var band := LullBand.of(self)
	if _with_band and band != null:
		return float(band.about(band.tune).get("tempo", 120.0))
	return SPEEDS[clampi(level, 0, SPEEDS.size() - 1)]


func _begin() -> void:
	var shoes := LullBackShoes.near(self)
	if shoes != null and not shoes.worn:
		shoes.wear(true, _station.player)
		say("You borrow the tap shoes.")
	for foot: Node3D in _feet:
		foot.show()
	_queue.clear()
	_beat = 0.0
	_with_band = false
	_rounds = 0
	heard = []
	turn = Turn.COUNT
	_ends = 8.0
	_follow(0.0)
	_ends = ceilf(_beat / 4.0) * 4.0 + 8.0
	for i: int in 4: # He counts it in on the rim.
		_strike(_ends - 4.0 + i, 0.8, "rim")
	_station.say_hint(HINT)
	_speak("hello" if trades == 0 else "again")
	set_process(true)


func _end() -> void:
	set_process(false)
	_queue.clear()
	for foot: Node3D in _feet:
		foot.hide()
	if _rounds > 1:
		_speak("bye")


## Keeps to the band's beat while it plays, bar for bar, and to our own when it doesn't.
func _follow(delta: float) -> void:
	var band := LullBand.of(self)
	var now := band.beat_now() if band != null and band.playing else 0.0
	if now <= 0.0:
		_with_band = false
		_beat += delta * speed() / 60.0
		return
	if not _with_band or absf(now + _shift - _beat) > 1.5:
		_shift = ceilf((_beat - now) / 4.0) * 4.0
		_with_band = true
	_beat = maxf(_beat, now + _shift)


func _process(delta: float) -> void:
	_follow(delta)
	var due := _queue.filter(func(one: Array) -> bool: return float(one[0]) <= _beat)
	if not due.is_empty():
		_queue = _queue.filter(func(one: Array) -> bool: return float(one[0]) > _beat)
		for one: Array in due:
			(one[1] as Callable).call()
	if _beat >= _ends:
		_change()
	for i: int in 2:
		_tilt[i] = lerpf(_tilt[i], 0.0, 1.0 - exp(-13.0 * delta))
		_hop[i] = lerpf(_hop[i], 0.0, 1.0 - exp(-17.0 * delta))
		_reach[i] = lerpf(_reach[i], 0.0, 1.0 - exp(-6.0 * delta))
		_feet[i].position = Vector3((i * 2 - 1) * 0.12, LANDS + _hop[i], -0.2 - _reach[i])
		_feet[i].rotation.x = _tilt[i]
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-9.0 * delta))
	var sway := sin(_beat * PI) * 0.006
	var eye := EYE + Vector3(sin(_beat * PI / 2.0) * 0.012, sway - _dip, 0)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, -0.92, -1.0)), eye - _station.position)


func _change() -> void:
	var from := _ends
	_ends += LullBackHatch.FOUR
	if turn == Turn.HIS:
		turn = Turn.MINE
		heard = heard.filter(func(hit: Array) -> bool: return float(hit[0]) > 15.6).map(func(hit: Array) -> Array: return [0.0, hit[1]]) # Early on the one still counts.
		_broke = false
		_station.say_hint("Your four.      " + HINT)
	else:
		if turn == Turn.MINE:
			_listen()
		turn = Turn.HIS
		heard = []
		his = LullBackHatch.phrase(level, answer, _dice)
		for hit: Array in his:
			_strike(from + float(hit[0]), float(hit[1]), String(hit[2]))
		_station.say_hint("Little Hatch has four.      " + HINT)
	if not _with_band: # His foot keeps two and four.
		for i: int in 8:
			_queue.append([from + 1.0 + i * 2.0, func() -> void: sound("jazz_back_hat", _pad(), -9.0, randf_range(0.97, 1.03))])


## The end of the player's four.
func _listen() -> void:
	answer = LullBackHatch.tidy(heard)
	_rounds += 1
	if answer.size() >= 3:
		trades += 1
		Lull.mark(self, "tap")
		var home := club()
		if home != null:
			home.tell(&"tapped", {"trades": trades, "hits": answer.size()})
	var line := LullBackHatch.remark(answer, his, _broke)
	if answer.size() >= 3 and level < SPEEDS.size() - 1 and _rounds % 2 == 1 or _rounds % 4 == 0 and answer.size() >= 3:
		level = mini(level + 1, SPEEDS.size() - 1)
		if level == SPEEDS.size() - 1:
			line = "daring"
	var jackets := LullBackRail.worn_near(self)
	if _rounds == 2 and jackets != "":
		line = "jacket"
	elif _rounds == 3 and _with_band:
		line = "band"
	if line != _said or _rounds % 2 == 0:
		_speak(line)
	_said = line


func _speak(line: String) -> void:
	if ["rest", "good"].has(line):
		line += "_%d" % (1 + _rounds % 2)
	_voice.speak("jazz_back/hatch_" + line)


func _strike(at: float, force: float, stroke: String) -> void:
	_queue.append([at, func() -> void:
		var id: String = {"rim": "jazz_back_pad_rim", "buzz": "jazz_back_pad_buzz", "soft": "jazz_back_pad_soft"}.get(stroke, "jazz_back_pad_%d" % (randi() % 3))
		sound(id, _pad(), 6.0 + linear_to_db(clampf(force, 0.1, 1.0)), randf_range(0.98, 1.02))])


func _pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	for key: StringName in KEYS:
		if event.is_action_pressed(key):
			move(KEYS[key])
			return


## Dances one move, now. A break waits for the next beat.
func move(which: StringName) -> void:
	if _beat < _busy_until:
		return
	var from := _beat
	if which == &"break":
		from = ceilf(_beat - 0.12)
		_busy_until = from + 3.2
	for part_of: Array in MOVES[which]:
		var at := from + float(part_of[1])
		if at <= _beat:
			_land(part_of, which)
		else:
			_queue.append([at, _land.bind(part_of, which)])


func _land(part_of: Array, which: StringName) -> void:
	var kind := String(part_of[0])
	var force := float(part_of[2])
	var foot := int(part_of[3])
	if which in [&"heel", &"toe", &"stamp", &"flap"] and _tilt[foot] != 0.0 and absf(_tilt[foot]) > 0.12:
		foot = 1 - foot # The other one is freer.
	_tilt[foot] = {"heel": 0.34, "toe": -0.4, "brush": -0.3, "stamp": 0.0, "slide": 0.0}[kind]
	_hop[foot] = {"heel": 0.012, "toe": 0.02, "brush": 0.035, "stamp": 0.05, "slide": 0.0}[kind]
	if kind in ["brush", "slide"]:
		_reach[foot] = 0.09 if kind == "brush" else 0.24
	_dip += 0.012 * force if kind != "stamp" else 0.03
	var shoes := LullBackShoes.near(self)
	if shoes != null:
		shoes.hit(kind, linear_to_db(force) + 2.0)
	heard.append([_beat - (_ends - LullBackHatch.FOUR), force])
	if which == &"break" and turn == Turn.MINE:
		_broke = true


func capture() -> Dictionary:
	return {"trades": trades, "level": level, "answer": answer}


func restore(state: Dictionary) -> void:
	trades = int(state.get("trades", 0))
	level = mini(int(state.get("level", 0)), 3) # He eases back in.
	answer = (state.get("answer", []) as Array).duplicate(true)
