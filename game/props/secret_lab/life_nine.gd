class_name LabLifeNine
extends LabLife
## Specimen 9: what it wants, what it notices and what it remembers.
## LabLifeNineBody is how it looks.
##
## The origin is the middle of the habitat's floor, and all places here are [x, z]
## from there. They must match the plan in tools/floors/lab_life.py.
##
## It trusts the player a little more for every quiet moment, and a lot more for a
## dish it likes. It does nothing at all while nobody is in these two rooms.

## It made up its mind about a dish. For the feeding record.
signal tasted(try: Dictionary)
signal calmed

enum Doing { HIDE, PEEK, WATCH, WANDER, BASK, SLEEP, BALL, MIRROR, LIGHT, SNIFF, EAT, REFUSE, SING, GIVE, TOUCH, FOLLOW }

const HALF := Vector2(3.05, 2.2)
const NEST := Vector2(1.95, 1.05)
const TENT_MOUTH := Vector2(1.0, 0.42)
const TENT_MIDDLE := Vector2(2.15, 1.18)
const DOOR_IN := Vector2(-2.6, 0.0)
const DOOR_OUT := Vector2(-3.65, 0.0)
## Where a dish stands once the hatch has taken it in.
const DISH := Vector2(-2.62, -1.45)
const SUNNY := Vector2(0.5, -1.2)
const GLASS := Vector2(1.72, -1.15)
const MIRROR := Vector2(2.6, -1.25)
## The part of the room outside that it may walk in.
const OUTSIDE := Rect2(-6.0, -2.4, 2.65, 3.5)
## [x, z, radius] of things to walk around.
const IN_THE_WAY: Array[Vector3] = [Vector3(-0.35, 1.4, 0.62), Vector3(1.2, -1.85, 0.22), Vector3(2.6, -1.25, 0.32), Vector3(-1.75, 1.75, 0.42), Vector3(-2.62, -1.45, 0.2), Vector3(-2.6, 1.05, 0.25)]
const TENT := 0.8
const SIZE := 0.24
const NOTES: Array[int] = [0, 2, 4, 7, 9, 12]
const GIFTS: Array[Array] = [
	["Button", "A brass button. The colonel has been one short since 1953."],
	["Teaspoon", "A canteen teaspoon, licked very clean. No, sat on very clean."],
	["Luggage tag", "A luggage tag. On the back, in pencil: HOME, with a question mark."],
	["Paper clip", "A paper clip, bent. If you hold it right, it is a small portrait of you."],
]
const AWAKE := 60.0

## How much it trusts the visitor, from 0 to 1.
var trust := 0.0
var visits := 0
var meals := 0
## Every dish so far: {"foods", "heat", and what it made of it}.
var tries: Array[Dictionary] = []
var song: Array[int] = []
var knows_song := false
var gifts := 0
var copied := 0
var doing := Doing.HIDE
var at := NEST
var heading := 0.0
## Set by the things in its habitat.
var sun_is_on := false

var body: LabLifeNineBody

var _since := 0.0
var _think := 0.0
var _calm := 0.0
var _player_at := Vector2.ZERO
var _player_speed := 0.0
var _last_player := Vector3.INF
var _goal := NEST
var _path: Array[Vector2] = []
var _heard := Vector3.INF
var _heard_for := 0.0
var _heard_notes: Array[int] = []
var _note_pause := 0.0
var _singing: Array[int] = []
var _next_note := 0.0
var _hop := -1.0
var _step := 0.0
var _dish: LabLifeDish
var _dish_done := Callable()
var _verdict: Dictionary = {}
var _spot := Vector2.INF
var _spot_for := 0.0
var _crouched_for := 0.0
var _is_copying := false
var _greeted := false
var _alone := 0.0
var _purr: AudioStreamPlayer3D
var _snore: AudioStreamPlayer3D
var _touch: Interactable
var _gift: Node3D
var _told: Array = []
var _is_near := false
var _bored := 0.0


func _ready() -> void:
	add_to_group(NINE)
	remember()
	body = LabLifeNineBody.new()
	add_child(body)
	_purr = loop("loop_lab_life_nine_purr", Vector3(0, 0.2, 0), -9.0, 7.0, body)
	_snore = loop("loop_lab_life_nine_sleep", Vector3(0, 0.2, 0), -14.0, 6.0, body)
	_touch = handle("Hold out a hand", Vector3(0.42, 0.5, 0.42), Vector3(0, 0.25, 0), _on_touched, body)
	_touch.name = "Touch"
	body.look = Vector3(0, 0.4, 2)
	body.shy(1.0)
	_place()
	body.settle()
	every(0.5, _look_about)
	set_process(false)
	FloorManager.when_complete(_arrive)


func _exit_tree() -> void:
	if _dish != null:
		_dish_done = Callable()


## Runs once the floor and what was saved are in.
func _arrive() -> void:
	visits += 1
	if trust >= 0.5: # It heard the elevator, and knows who that is.
		at = Vector2(-1.7, -0.3)
		doing = Doing.WATCH
	_place()


func capture() -> Variant:
	return {"trust": trust, "visits": visits, "meals": meals, "tries": tries, "song": song, "knows": knows_song, "gifts": gifts, "copied": copied, "told": _told}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	trust = float(saved.get("trust", 0.0))
	visits = int(saved.get("visits", 0))
	meals = int(saved.get("meals", 0))
	gifts = int(saved.get("gifts", 0))
	copied = int(saved.get("copied", 0))
	knows_song = bool(saved.get("knows", false))
	tries.assign(saved.get("tries", []))
	song.assign((saved.get("song", []) as Array).map(func(note: Variant) -> int: return int(note)))
	_told = (saved.get("told", []) as Array).duplicate()


# What others tell it

## Something made a noise at a place in the world.
func hear(place: Vector3, interest := 0.5) -> void:
	if to_local(place).length() > 9.0:
		return
	_heard = place
	_heard_for = 1.2 + interest * 1.6
	if doing == Doing.SLEEP and interest > 0.6:
		_begin(Doing.WATCH)


## One of the chime bars was struck, counted from the left.
func hear_note(note: int) -> void:
	if not _heard_notes.is_empty() and _note_pause <= 0.0:
		_heard_notes.clear()
	_heard_notes.append(note)
	if _heard_notes.size() > 7:
		_heard_notes.pop_front()
	_note_pause = 1.5
	body.kick(&"curl_l", -9.0)
	body.kick(&"flash", 3.0)
	if doing in [Doing.SLEEP, Doing.BASK]:
		_begin(Doing.WATCH)


## A flashlight's spot lies here on the habitat's floor, in the world.
func see_spot(place: Vector3) -> void:
	var local := to_local(place)
	_spot = Vector2(local.x, local.z)
	_spot_for = 0.4


## A dish stands at the hatch. `done` is told what became of it: &"eaten" or &"left".
func offer(dish: LabLifeDish, done: Callable) -> void:
	_dish = dish
	_dish_done = done
	_verdict = {}
	if doing == Doing.SLEEP:
		_begin(Doing.WATCH)
	_heard = to_global(Vector3(DISH.x, 0.2, DISH.y))
	_heard_for = 3.0


func take_back() -> void:
	_dish = null
	_dish_done = Callable()
	if doing in [Doing.SNIFF, Doing.REFUSE]:
		_begin(Doing.WATCH)


## Someone knocked on the glass.
func tapped(place: Vector3) -> void:
	hear(place, 1.0)
	if trust < 0.2:
		_startle()
	else:
		body.kick(&"tall", 2.0)
		flash(2)


func bedtime() -> void:
	if doing not in [Doing.EAT, Doing.SNIFF]:
		_begin(Doing.SLEEP)


func is_asleep() -> bool:
	return doing == Doing.SLEEP and _since > 2.0 and _path.is_empty()


## Lights up, a number of times.
func flash(times: int) -> void:
	for i: int in times:
		after(0.01 + i * 0.28, func() -> void: body.kick(&"flash", 9.0))


# The clock

func _look_about() -> void:
	var player := visitor()
	if player == null:
		return
	var local := to_local(player.global_position)
	var is_here := absf(local.y) < 2.5 and local.x > -8.2 and local.x < 3.4 and local.z > -11.6 and local.z < 2.6
	if is_here and not _is_near:
		_last_player = Vector3.INF
		_greeted = _greeted and _alone < 40.0
	_alone = 0.0 if is_here else _alone + 0.5
	_is_near = is_here
	if not is_here:
		_purr.stop()
		_snore.stop()
	set_process(is_here)


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_since += delta
	_notice(delta)
	_think -= delta
	if _think <= 0.0:
		_think = 0.35
		_decide()
	_act(delta)
	_walk(delta)
	_listen(delta)
	_look(delta)
	body.update(delta)
	_place()
	_voice()


func _notice(delta: float) -> void:
	var player := visitor()
	var place := to_local(player.global_position)
	_player_at = Vector2(place.x, place.z)
	_player_speed = 0.0 if _last_player == Vector3.INF or delta <= 0.0 else lerpf(_player_speed, _last_player.distance_to(place) / delta, 0.3)
	_last_player = place
	_heard_for = maxf(_heard_for - delta, 0.0)
	_spot_for = maxf(_spot_for - delta, 0.0)
	var gap := _gap()
	_bored = _bored + delta if gap > 4.5 or _player_speed < 0.1 else 0.0
	if _player_speed < 0.5 and gap < 9.0:
		_calm += delta
		if doing != Doing.SLEEP and trust < 0.45:
			trust = minf(trust + delta * 0.006, 0.45)
	else:
		_calm = maxf(_calm - delta * _player_speed * 0.6, 0.0)
	_copy(delta, player)


func _gap() -> float:
	return at.distance_to(_player_at)


func _is_crouching(player: Player) -> bool:
	return player.seat == null and player.station == null and player.camera.global_position.y - player.global_position.y < 1.35


## The nearest it lets the visitor come.
func comfort() -> float:
	var near := lerpf(2.3, 0.35, clampf(trust / 0.6, 0.0, 1.0))
	return near * (0.55 if _is_crouching(visitor()) else 1.0)


## It does what the visitor does: goes low when they do, and up when they do.
func _copy(delta: float, player: Player) -> void:
	var is_free := doing in [Doing.WATCH, Doing.PEEK, Doing.FOLLOW]
	_crouched_for = _crouched_for + delta if _is_crouching(player) and _gap() < 5.5 else 0.0
	if is_free and _crouched_for > 0.5 and not _is_copying:
		_is_copying = true
		copied += 1
		noise_from_body("lab_life_nine_chirp", -12.0)
		tell_once("copy", "It crouched when you did.")
	elif _is_copying and (_crouched_for == 0.0 or not is_free):
		_is_copying = false
		if is_free:
			body.kick(&"tall", 6.0)
			body.kick(&"rise", 1.4)


# Making up its mind

func _decide() -> void:
	if doing in [Doing.EAT, Doing.REFUSE, Doing.SING, Doing.GIVE, Doing.TOUCH]:
		return
	var gap := _gap()
	if doing != Doing.HIDE and trust < 0.55 and (gap < comfort() * 0.8 or (_player_speed > 3.4 and gap < 3.6)):
		_startle()
		return
	if doing == Doing.HIDE:
		if _calm > 3.5 and gap > comfort() * 0.7:
			_begin(Doing.PEEK)
		return
	if _dish != null and _dish_done.is_valid() and _verdict.is_empty():
		_mind_dish()
		return
	if _spot_for > 0.0 and doing != Doing.PEEK:
		if doing != Doing.LIGHT:
			_begin(Doing.LIGHT)
		return
	match doing:
		Doing.PEEK:
			if _since > 5.0 and _calm > 5.0:
				tell_once("out", "Specimen 9 has come out to look at you.")
				noise_from_body("lab_life_nine_ask", -9.0)
				_begin(Doing.WATCH)
		Doing.WATCH:
			if not _greeted and gap < 4.5:
				_greet()
			elif _since > 5.0:
				_choose()
		Doing.LIGHT:
			if _spot_for <= 0.0:
				flash(1)
				_begin(Doing.WATCH)
		Doing.WANDER, Doing.BALL, Doing.MIRROR, Doing.FOLLOW:
			if _since > (14.0 if doing == Doing.FOLLOW else 9.0) and _path.is_empty():
				_begin(Doing.WATCH)
		Doing.BASK:
			if not sun_is_on or _since > 40.0:
				_begin(Doing.WATCH)
		Doing.SLEEP:
			if _since > AWAKE and _bored < 4.0:
				noise_from_body("lab_life_nine_yawn", -8.0)
				body.kick(&"tall", 3.0)
				_begin(Doing.WATCH)


func _greet() -> void:
	_greeted = true
	if visits < 2 and trust < 0.5:
		return
	noise_from_body("lab_life_nine_hello", -6.0)
	flash(3)
	_hop = 0.0
	if visits > 1:
		if tell_once("again", "It knows you."):
			pass
		if knows_song:
			after(1.8, func() -> void: _sing(song))


func _choose() -> void:
	var outside := _player_at.x < -HALF.x - 0.2 and OUTSIDE.grow(0.8).has_point(_player_at)
	if trust > 0.6 and outside and randf() < 0.7:
		_begin(Doing.FOLLOW)
	elif sun_is_on and randf() < 0.45:
		_begin(Doing.BASK)
	elif _bored > 45.0:
		_begin(Doing.SLEEP)
	else:
		_begin([Doing.WANDER, Doing.BALL, Doing.BALL, Doing.MIRROR, Doing.WATCH].pick_random())


func _mind_dish() -> void:
	if doing == Doing.SNIFF:
		return
	var from_dish := _player_at.distance_to(DISH)
	var shy := lerpf(1.7, 0.0, clampf(trust / 0.5, 0.0, 1.0)) * (0.5 if _is_crouching(visitor()) else 1.0)
	if from_dish < shy:
		if _since > 2.0:
			tell_once("step_back", "It would like the dish. It would also like you a little farther away.")
		return
	_begin(Doing.SNIFF)


func _begin(what: Doing) -> void:
	doing = what
	_since = 0.0
	_path.clear()
	body.breath_rate = 1.5
	body.want_all({&"tall": 1.0, &"sag": 0.05, &"lean_x": 0.0, &"lean_z": 0.0, &"twist": 0.0, &"reach": 0.25, &"spread": 0.3, &"lids": 0.0, &"glow": 0.35, &"tail": 1.1, &"wag": 0.0, &"rise": 0.0, &"roll": 0.0})
	body.shy(clampf(0.5 - trust, 0.0, 0.5))
	match what:
		Doing.HIDE:
			_go(NEST, 0.02)
		Doing.PEEK:
			_go(TENT_MOUTH)
		Doing.WATCH:
			_go(_viewpoint())
		Doing.WANDER:
			_go(Vector2(randf_range(-2.3, 1.2), randf_range(-1.6, 0.6)))
		Doing.BASK:
			_go(SUNNY)
		Doing.SLEEP:
			_go(NEST, 0.02)
		Doing.MIRROR:
			_go(GLASS)
		Doing.SNIFF:
			_go(DISH + Vector2(0.42, 0.1))
		Doing.REFUSE:
			_go(DISH + Vector2(0.75, 0.3))


## Somewhere to see the visitor from, at a polite distance.
func _viewpoint() -> Vector2:
	var near := comfort() + 0.55
	var inside := _player_at.clamp(-HALF + Vector2.ONE * 0.45, HALF - Vector2.ONE * 0.45)
	var away := (at - _player_at).normalized() if _gap() > 0.05 else Vector2.RIGHT
	var spot := _player_at + away * near
	if spot.distance_to(inside) > 2.0 or not Rect2(-HALF, HALF * 2.0).grow(-0.4).has_point(spot):
		spot = inside
		if spot.distance_to(_player_at) < near:
			spot += (Vector2.ZERO - spot).normalized() * (near - spot.distance_to(_player_at))
	return spot


# Doing it

func _act(delta: float) -> void:
	var is_there := _path.is_empty()
	match doing:
		Doing.HIDE:
			body.shy(1.0)
			body.want_all({&"tall": 0.72, &"sag": 0.2, &"glow": 0.12, &"tail": 2.0})
		Doing.PEEK:
			if is_there:
				var lean := 0.5 + 0.5 * sin(_since * 0.9)
				_face(_player_at, delta)
				body.want_all({&"tall": 0.85 + lean * 0.25, &"lean_z": lean * 0.25, &"glow": 0.3})
				body.shy(0.95 - lean * 0.45)
		Doing.WATCH:
			if is_there:
				_face(_player_at, delta)
				var eager := clampf(trust * 1.2, 0.0, 1.0)
				body.shy(clampf(0.45 - trust, 0.0, 1.0))
				body.want_all({&"tall": 1.0 + 0.1 * sin(_since * 0.8) * eager, &"wag": eager * 0.5, &"glow": 0.35 + 0.3 * eager, &"lean_z": 0.08, &"twist": 0.0})
				if _is_copying:
					body.want_all({&"tall": 0.62, &"sag": 0.22, &"reach": 0.7})
				elif absf(sin(_since * 0.37)) > 0.96:
					body.want(&"roll", 0.12 * signf(sin(_since * 0.37))) # A tilted head.
				else:
					body.want(&"roll", 0.0)
				if _since > 2.5 and (_gap() > comfort() + 1.6 or _gap() < comfort()) and not _is_copying:
					_go(_viewpoint())
		Doing.WANDER:
			if is_there:
				body.want_all({&"lean_z": 0.35, &"reach": 1.4 + 0.3 * sin(_since * 3.0), &"tall": 0.92})
		Doing.BASK:
			if is_there:
				_face(at + Vector2(0.4, 1.0), delta)
				body.shy(0.0)
				body.want_all({&"tall": 0.6, &"sag": 0.42, &"lids": 0.7, &"glow": 0.8, &"spread": 0.9, &"tail": 0.3})
				if _since > 6.0:
					tell_once("sun", "It is lying in the sun. The sun has a cord.")
		Doing.SLEEP:
			if is_there:
				_face(at + Vector2(-1.0, -0.6), delta)
				body.breath_rate = 1.05
				body.shy(0.85)
				body.want_all({&"tall": 0.58 , &"sag": 0.36, &"lids": 1.0, &"glow": 0.12, &"reach": 1.5, &"tail": 2.6})
		Doing.BALL:
			_play_ball(delta)
		Doing.MIRROR:
			if is_there:
				_face(MIRROR, delta)
				body.shy(0.1)
				var bow := sin(_since * 1.7)
				body.want_all({&"lean_z": 0.12 + 0.22 * maxf(bow, 0.0), &"tall": 1.05 + 0.1 * bow, &"roll": 0.16 * sin(_since * 0.85), &"wag": 0.5})
				if _since > 5.0 and body.value(&"flash") < 0.05 and randf() < delta * 0.6:
					body.kick(&"flash", 8.0)
		Doing.LIGHT:
			var spot := _spot.clamp(-HALF + Vector2.ONE * 0.35, HALF - Vector2.ONE * 0.35)
			if spot.distance_to(at) > 0.2:
				if _path.is_empty() or _path[-1].distance_to(spot) > 0.25:
					_go(spot)
			elif _hop < 0.0 and randf() < delta * 2.0:
				_hop = 0.0
				noise_from_body("lab_life_nine_hop", -9.0)
				body.kick(&"flash", 10.0)
			body.shy(0.0)
			body.want_all({&"lean_z": 0.3, &"glow": 0.9, &"wag": 1.0})
			tell_once("light", "It answers the light with its own.")
		Doing.FOLLOW:
			if is_there:
				_face(_player_at, delta)
				body.shy(0.0)
				body.want_all({&"wag": 0.8, &"glow": 0.6, &"tall": 1.1 if not _is_copying else 0.62})
			if _gap() > 1.25 and _player_speed < 3.0:
				var near := _player_at + (at - _player_at).normalized() * 0.95
				near = near.clamp(OUTSIDE.position, OUTSIDE.end) if _player_at.x < -HALF.x else near
				if (_path.is_empty() or _path[-1].distance_to(near) > 0.5) and near.distance_to(at) > 0.3:
					_go(near)
		Doing.SNIFF:
			_sniff(delta, is_there)
		Doing.EAT:
			_eat(delta)
		Doing.REFUSE:
			if is_there:
				_face(DISH, delta)
				body.shy(0.75)
				body.want_all({&"tall": 0.88, &"lean_z": -0.14})
			if _since > 4.0:
				_begin(Doing.WATCH)
		Doing.SING:
			_face(_player_at, delta)
			_next_note -= delta
			if _next_note <= 0.0:
				if _singing.is_empty():
					_begin(Doing.WATCH)
				else:
					_next_note = 0.42
					var note: int = _singing.pop_front()
					noise_from_body("lab_life_nine_sing", -6.0, pow(2.0, (NOTES[clampi(note, 0, 5)] + 3) / 12.0))
					body.kick(&"flash", 9.0)
					body.kick(&"tall", 1.4)
		Doing.GIVE:
			_bring_gift(delta, is_there)
		Doing.TOUCH:
			_face(_player_at, delta)
			body.shy(0.0)
			body.want_all({&"lean_z": 0.34, &"tall": 1.12, &"reach": 0.9 + 0.12 * sin(_since * 5.0), &"spread": 0.12, &"glow": 0.95, &"lids": 0.45})
			if _since > 4.0 or _gap() > 1.6:
				_begin(Doing.WATCH)


func _sniff(delta: float, is_there: bool) -> void:
	body.want(&"wag", 0.4)
	if not is_there:
		return
	if _dish == null:
		_begin(Doing.WATCH)
		return
	_face(DISH, delta)
	body.shy(0.0)
	body.want_all({&"lean_z": 0.42, &"reach": 1.5 + 0.18 * sin(_since * 7.0), &"spread": 0.08, &"tall": 0.92})
	if _since > 3.0 and _verdict.is_empty():
		_verdict = LabLifeFood.verdict(_dish.foods, _dish.heat)
		var likes := LabLifeFood.is_liked(_verdict)
		var try := {"foods": _dish.foods.duplicate(), "heat": roundi(_dish.heat), "liked": likes}
		try.merge(_verdict)
		tries.append(try)
		if tries.size() > 40:
			tries.pop_front()
		tasted.emit(try)
		if likes:
			_begin(Doing.EAT)
			return
		noise_from_body("lab_life_nine_no", -7.0)
		body.kick(&"lean_z", -4.0)
		flash(_verdict.values().count(true))
		say(remark(_verdict, _dish.foods.is_empty()), 6.0)
		_tell_dish(&"left")
		_begin(Doing.REFUSE)


## What a careful observer would write down about a dish it did not eat.
static func remark(judged: Dictionary, is_empty := false) -> String:
	if is_empty:
		return "It looks into the dish, and then at you."
	if not judged.smell:
		return "It smelled that from there. It pushed the dish an inch away, politely."
	var words := PackedStringArray()
	words.append("It likes the color." if judged.color else "It does not care for the color.")
	words.append("It listened, and was pleased." if judged.noise else "It listened to the food and heard nothing.")
	if not judged.warmth:
		words.append("It is too cold.")
	return " ".join(words)


## It has no mouth. It sits on its dinner.
func _eat(delta: float) -> void:
	var up := 0.16
	if _since < 0.9: # Hop on.
		var part := clampf(_since / 0.8, 0.0, 1.0)
		at = (DISH + Vector2(0.42, 0.1)).lerp(DISH, smoothstep(0.0, 1.0, part))
		body.want(&"rise", up + 0.24 * sin(part * PI))
		if _since - delta <= 0.0:
			noise_from_body("lab_life_nine_hop", -8.0)
		return
	if _since - delta < 0.9:
		noise_from_body("lab_life_nine_eat", -3.0)
		_tell_dish(&"eaten")
	if _since < 5.4:
		body.shy(0.0)
		body.want_all({&"rise": up, &"tall": 0.74 + 0.05 * sin(_since * 11.0), &"sag": 0.24, &"lids": 0.85, &"glow": 1.4, &"wag": 1.2, &"spread": 0.6 + 0.2 * sin(_since * 5.5), &"roll": 0.07 * sin(_since * 5.5)})
		_face(at + Vector2(1.0, 0.25), delta)
		return
	if _since < 6.2:
		at = DISH.lerp(DISH + Vector2(0.6, 0.15), smoothstep(0.0, 1.0, (_since - 5.4) / 0.8))
		body.want_all({&"rise": up * (1.0 - (_since - 5.4) / 0.8), &"tall": 1.15, &"lids": 0.0})
		return
	meals += 1
	_dish = null
	_dish_done = Callable()
	trust = minf(maxf(trust, 0.45) + 0.25, 1.0)
	noise_from_body("lab_life_nine_hello", -5.0)
	flash(4)
	SecretLab.stamp(self, "life")
	fact("lab_life_fed")
	calmed.emit()
	if meals > 1:
		say("Clean dish. It looks at you, and then at the dish, and then at you.", 5.0)
	if gifts < GIFTS.size() and _gift == null:
		after(3.4, func() -> void:
			if doing in [Doing.WATCH, Doing.WANDER, Doing.BALL, Doing.MIRROR, Doing.FOLLOW, Doing.BASK]:
				_begin(Doing.GIVE)
				_go(NEST, 0.02))
	_hop = 0.0
	_begin(Doing.WATCH)


func _tell_dish(what: StringName) -> void:
	if _dish_done.is_valid():
		_dish_done.call(what)


## It goes to its tent and comes back with something of its own.
func _bring_gift(delta: float, is_there: bool) -> void:
	body.shy(0.0)
	body.want_all({&"glow": 0.9, &"wag": 0.8})
	if not is_there:
		return
	if _gift == null:
		if at.distance_to(NEST) > 0.4:
			_go(NEST, 0.02)
			return
		_gift = _make_gift(gifts)
		body.add_child(_gift)
		_gift.position = Vector3(0, 0.12, 0.3)
		noise_from_body("lab_life_nine_chirp", -8.0)
		var to := _player_at + (Vector2.ZERO - _player_at).normalized() * 0.9
		_go(to.clamp(-HALF + Vector2(0.5, 0.5), HALF - Vector2(0.5, 0.5)))
		return
	_face(_player_at, delta)
	body.want_all({&"lean_z": 0.4, &"tall": 0.8})
	if _since > 2.0:
		var place := _gift.global_position
		body.remove_child(_gift)
		add_child(_gift)
		_gift.global_position = Vector3(place.x, global_position.y + 0.02, place.z)
		var words_ := String(GIFTS[gifts][0]).to_lower()
		handle("Take the " + words_, Vector3(0.2, 0.2, 0.2), Vector3(0, 0.06, 0), _take_gift, _gift)
		noise_from_body("lab_life_nine_ask", -7.0)
		say("It has brought you something, and put it down where you can reach.", 5.0)
		_begin(Doing.WATCH)


func _make_gift(which: int) -> Node3D:
	var made := Node3D.new()
	match which:
		0:
			lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.017, 0.003), Vector2(0.012, 0.007), Vector2(0, 0.009)], Vector3.ZERO, "brass", made)
		1:
			part(Shapes.sphere(Vector3(0.032, 0.007, 0.044), Blocks.material("chrome")), Vector3(0, 0.005, 0.05), made)
			tube([Vector3(0, 0.006, 0.03), Vector3(0, 0.012, -0.01), Vector3(0, 0.007, -0.07)], 0.0028, "chrome", made)
		2:
			rounded(Vector3(0.05, 0.003, 0.085), 0.001, Vector3(0, 0.003, 0), "#b98a50 r0.7", made)
			tube([Vector3(0, 0.004, -0.035), Vector3(0.02, 0.008, -0.07), Vector3(-0.005, 0.004, -0.09)], 0.0012, "#e6dfc9 r0.9", made)
		_:
			tube([Vector3(0.012, 0.002, -0.02), Vector3(0.014, 0.002, 0.018), Vector3(0, 0.002, 0.026), Vector3(-0.013, 0.002, 0.016), Vector3(-0.01, 0.01, -0.012), Vector3(0, 0.026, -0.016), Vector3(0.007, 0.03, 0.002)], 0.0011, "chrome", made)
	return made


func _take_gift(player: Player) -> void:
	var data := GIFTS[gifts]
	var held := Held.new(&"lab_life_gift", data[0], Vector3(0.05, 0.02, 0.08))
	held.add_child(_make_gift(gifts))
	held.verb = "Look closer"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.4, 0)), Vector3(0.13, -0.16, -0.34))
	held.on_use = func(_by: Player) -> void: Captions.say(self, data[1])
	Hands.of(player).take(held)
	Captions.say(self, data[1])
	gifts += 1
	trust = minf(trust + 0.1, 1.0)
	_gift.queue_free()
	_gift = null
	body.kick(&"rise", 1.6)
	flash(2)
	noise_from_body("lab_life_nine_hello", -8.0)


func _play_ball(delta: float) -> void:
	var ball_ := get_tree().get_first_node_in_group(&"lab_life_ball") as LabLifeBall
	if ball_ == null:
		_begin(Doing.WATCH)
		return
	var gap := at.distance_to(ball_.at)
	body.shy(0.0)
	body.want_all({&"wag": 0.8, &"glow": 0.6})
	if gap < 0.42:
		_face(ball_.at, delta)
		if ball_.speed.length() < 0.25 and _hop < 0.0:
			# To the visitor if they are in here, or nowhere much.
			var to := _player_at if Rect2(-HALF, HALF * 2.0).has_point(_player_at) else Vector2(randf_range(-1.8, 1.2), randf_range(-1.4, 0.5))
			ball_.push((to - ball_.at).normalized() * randf_range(1.0, 1.9))
			body.kick(&"lean_z", 6.0)
			noise_from_body("lab_life_nine_chirp", -11.0)
			if to == _player_at:
				tell_once("ball", "It rolled the ball to you.")
	elif _path.is_empty() or _path[-1].distance_to(ball_.at) > 0.5:
		_go(ball_.at + (at - ball_.at).normalized() * 0.3)


## It is startled, and goes back to its tent.
func _startle() -> void:
	noise_from_body("lab_life_nine_startle", -8.0)
	body.kick(&"rise", 2.2)
	body.kick(&"tall", -4.0)
	_calm = 0.0
	_begin(Doing.HIDE)
	tell_once("hide", "Something went into the tent. It may come out if you keep still, or make yourself small.")


# Walking

func _go(to: Vector2, _slack := 0.0) -> void:
	_path.clear()
	var from_out := at.x < -HALF.x - 0.05
	var to_out := to.x < -HALF.x - 0.05
	if at.distance_to(NEST) < 0.55 and to.distance_to(NEST) > 0.6:
		_path.append(TENT_MOUTH)
	if from_out != to_out:
		_path.append_array([DOOR_OUT, DOOR_IN] if from_out else [DOOR_IN, DOOR_OUT])
	if to.distance_to(NEST) < 0.1:
		_path.append(TENT_MOUTH)
	elif not to_out:
		for block: Vector3 in IN_THE_WAY:
			to = _outside_of(to, Vector2(block.x, block.y), block.z + SIZE)
		to = _outside_of(to, TENT_MIDDLE, TENT + 0.1)
		to = to.clamp(-HALF + Vector2.ONE * 0.3, HALF - Vector2.ONE * 0.3)
	_path.append(to)


static func _outside_of(point: Vector2, middle: Vector2, radius: float) -> Vector2:
	var away := point - middle
	if away.length() >= radius:
		return point
	return middle + (away.normalized() if away.length() > 0.01 else Vector2.LEFT) * radius


func _walk(delta: float) -> void:
	if _hop >= 0.0:
		_hop += delta
		body.want(&"rise", 0.26 * sin(clampf(_hop / 0.4, 0.0, 1.0) * PI))
		if _hop > 0.42:
			_hop = -1.0
			body.want(&"rise", 0.0)
			body.kick(&"tall", -3.0)
	if _path.is_empty():
		body.pace = move_toward(body.pace, 0.0, delta * 2.0)
		return
	var to := _path[0]
	var gap := to - at
	if gap.length() < 0.07:
		_path.pop_front()
		return
	var fast := 1.35 if doing == Doing.HIDE else (0.95 if doing in [Doing.LIGHT, Doing.BALL, Doing.FOLLOW] else 0.52)
	var speed := minf(fast, 0.18 + gap.length() * 2.6)
	var way := gap.normalized()
	if to not in [NEST, TENT_MOUTH, DOOR_IN, DOOR_OUT]:
		way = _around(way, to)
	var before := at
	at += way * speed * delta
	_turn_to(atan2(way.x, way.y), delta * 9.0)
	body.pace = lerpf(body.pace, before.distance_to(at) / maxf(delta, 0.001), 0.2)
	body.want(&"lean_z", 0.16 * speed)
	body.want(&"twist", 0.0)
	_step += before.distance_to(at)
	if _step > 0.17:
		_step = 0.0
		body.kick(&"tall", 0.9)
		sound("lab_life_nine_pat", body.position, -21.0, randf_range(0.9, 1.15))


## Bends the way ahead around things, so it slides past them.
func _around(way: Vector2, to: Vector2) -> Vector2:
	var blocks: Array[Vector3] = IN_THE_WAY.duplicate()
	blocks.append(Vector3(TENT_MIDDLE.x, TENT_MIDDLE.y, TENT))
	for block: Vector3 in blocks:
		var middle := Vector2(block.x, block.y)
		var reach := block.z + SIZE
		var off := middle - at
		if to.distance_to(middle) < reach * 0.95 or off.length() > reach + 0.35 or way.dot(off) < 0.0:
			continue
		var side := off.orthogonal().normalized()
		if side.dot(way) < 0.0:
			side = -side
		var near := clampf(1.0 - (off.length() - reach) / 0.35, 0.0, 1.0)
		way = way.lerp(side, near).normalized()
		if off.length() < reach:
			at -= off.normalized() * (reach - off.length()) * 0.2
	return way


func _face(point: Vector2, delta: float) -> void:
	var way := point - at
	if way.length() < 0.05:
		return
	var goal := atan2(way.x, way.y)
	# The head turns first, and the body only when it must.
	var off := wrapf(goal - heading, -PI, PI)
	body.want(&"twist", clampf(off, -0.9, 0.9))
	if absf(off) > 0.55 or body.pace > 0.02:
		_turn_to(goal, delta * 3.2)


func _turn_to(goal: float, by: float) -> void:
	heading = rotate_toward(heading, goal, by)


func _place() -> void:
	body.position = Vector3(at.x, 0.015 if absf(at.x) < HALF.x else 0.0, at.y)
	body.rotation.y = heading


# Eyes, ears and voice

func _look(_delta: float) -> void:
	var player := visitor()
	var goal := player.camera.global_position
	if _spot_for > 0.0:
		goal = to_global(Vector3(_spot.x, 0, _spot.y))
	elif _heard_for > 0.0 and doing not in [Doing.EAT, Doing.SLEEP]:
		goal = _heard
	elif doing in [Doing.SNIFF, Doing.REFUSE] and _dish != null:
		goal = to_global(Vector3(DISH.x, 0.1, DISH.y))
	elif doing == Doing.MIRROR:
		goal = to_global(Vector3(MIRROR.x, 0.4, MIRROR.y))
	var local := body.to_local(goal)
	body.look = body.look.lerp(local, 0.16)
	if _path.is_empty() and doing in [Doing.WATCH, Doing.PEEK, Doing.FOLLOW] and _heard_for > 0.0:
		body.want(&"twist", clampf(atan2(local.x, local.z), -1.1, 1.1))


func _listen(delta: float) -> void:
	if _heard_notes.is_empty() or _note_pause <= 0.0:
		return
	_note_pause -= delta
	if _note_pause > 0.0 or doing in [Doing.EAT, Doing.SNIFF, Doing.GIVE]:
		return
	if doing == Doing.HIDE: # It answers from in there, very quietly.
		noise_from_body("lab_life_nine_sing", -15.0, pow(2.0, (NOTES[clampi(_heard_notes[-1], 0, 5)] + 3) / 12.0))
		body.kick(&"flash", 6.0)
		_calm += 2.0
		return
	if _heard_notes.size() < 2:
		_sing(_heard_notes)
		return
	var is_same := _heard_notes == song
	if is_same and not knows_song:
		knows_song = true
		say("It has learned your tune.", 4.0)
	elif not is_same and not (knows_song and _heard_notes.size() < 3):
		song = _heard_notes.duplicate()
		knows_song = false
		tell_once("sing", "It sang that back. Play it the same way again, and it may keep it.")
	trust = minf(trust + 0.04, maxf(trust, 0.55))
	var reply := _heard_notes.duplicate()
	if knows_song: # And adds one of its own.
		reply.append((reply[-1] + 2) % 6)
	_sing(reply)


func _sing(notes: Array[int]) -> void:
	if doing in [Doing.EAT, Doing.SNIFF, Doing.GIVE, Doing.HIDE]:
		return
	_begin(Doing.SING)
	_singing = notes.duplicate()
	_next_note = 0.25


func _on_touched(player: Player) -> void:
	if Hands.has(self, "dish"):
		say("It would like that at the hatch, please, where it can look at it first.")
		return
	if trust < 0.5 or doing in [Doing.HIDE, Doing.PEEK]:
		say("It draws back a little. Not yet.")
		_startle()
		return
	if doing in [Doing.EAT, Doing.GIVE]:
		return
	if doing == Doing.SLEEP:
		say("Asleep. It leans into your hand without waking.")
		return
	_begin(Doing.TOUCH)
	trust = minf(trust + 0.03, 1.0)
	noise_from_body("lab_life_nine_coo", -6.0)
	if not tell_once("touch", "Two fronds go over your hand, slowly, counting the fingers."):
		body.kick(&"flash", 7.0)
	_face_player(player)


func _face_player(player: Player) -> void:
	var local := to_local(player.global_position)
	_player_at = Vector2(local.x, local.z)


func _voice() -> void:
	var is_glad := doing == Doing.TOUCH or (doing == Doing.BASK and _path.is_empty())
	if is_glad != _purr.playing:
		if is_glad:
			_purr.play()
		else:
			_purr.stop()
	var asleep := is_asleep()
	if asleep != _snore.playing:
		if asleep:
			_snore.play()
		else:
			_snore.stop()
	_touch.prompt = "Hold out a hand" if doing != Doing.SLEEP else "Pat it"


func noise_from_body(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	Sounds.play(body, id, Vector3(0, 0.3, 0), volume_db, pitch)


## Shows a caption the first time only, ever. True if it did.
func tell_once(key: String, text: String) -> bool:
	if key in _told:
		return false
	_told.append(key)
	say(text, 5.0)
	return true
