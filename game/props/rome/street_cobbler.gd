class_name RomeStreetCobbler
extends Prop
## The cobbler's bench: a mender of bad soles. A worn shoe goes on the last, sole up.
## Pull off the old sole, choose a hide and cut it, punch it with the awl, stitch in time,
## and drive the tacks. Nothing can be spoiled, only done badly.
##
## Flavius and Marullus call through the window while the work goes on.

enum Step {NONE, PULL, CUT, PUNCH, STITCH, TACK, DONE}

const HOLES := 14
const TACKS := 5
const TOP := 1.005 # Where the sole lies.
const LAP := 9.0 # Seconds for the awl to go round.
const BEAT := 0.62
const EARLY := 0.17 # Seconds either side of the beat that count as on it.
const EYE := Vector3(0, 1.5, 0.4)
const FOCUS := Vector3(0, 0.985, 0.0)
## The tune the thread makes if it is pulled in time, in half steps.
const JIG: Array[int] = [0, 4, 7, 4, 9, 7, 4, 2, 5, 9, 12, 11, 7, 12]
const HINTS: Dictionary[Step, String] = {
	Step.PULL: "Hold [Space]  Pull off the old sole      [Esc]  Leave it for now",
	Step.CUT: "[A] [D]  Choose a hide      [Space]  Cut it",
	Step.PUNCH: "[Space]  Punch where the chalk is",
	Step.STITCH: "[A] [D]  Pull the thread, left and right, as the ring closes",
	Step.TACK: "Hold [Space]  Raise the hammer      Let go to strike",
}
## What the tribunes ask, and what a cobbler can say back: [his words, who answers].
const ASKED: Array[Dictionary] = [
	{"line": "trade", "answers": [["“A mender of bad soles.”", "knave"], ["“A surgeon to old shoes.”", "knave"], ["Keep working.", "knave"]]},
	{"line": "cobbler", "answers": [["“All that I live by is with the awl.”", "shop"], ["“If you be out, sir, I can mend you.”", "saucy"], ["Keep working.", "shop"]]},
	{"line": "hence", "answers": [["“We make holiday to see Caesar.”", "blocks"], ["“To wear out their shoes, to get myself into more work.”", "blocks"], ["Keep working.", "blocks"]]},
]

var pair := -1
var step := Step.NONE
var leather := 0
var pulled := 0.0
var punches: Array[float] = [] # How far each hole is off its mark, or -9 if it isn't there.
var stitches: Array[float] = [] # 1 tight, 0.3 loose.
var tacks: Array[float] = [] # How deep, from 0 to 1.
var struck: Array[float] = [] # How well.
var best := 0.0

var _station: PropStation
var _job: Node3D
var _old: Node3D
var _new: Node3D
var _work: Node3D
var _hides: Array[Node3D] = []
var _awl: Node3D
var _hammer: Node3D
var _ring: MeshInstance3D
var _cue: Label3D # Which hand is next.
var _marks: PackedVector2Array
var _walk := 0.0
var _beat := 0.0
var _lift := 0.0
var _swing := 0.0
var _busy := 0.0
var _voice: Voice
var _asked := 0
var _choices: Array = []
var _offered := 0.0


func _ready() -> void:
	remember()
	_marks = RomeStreetShoe.edge(HOLES, 0.0095)
	_station = station("Mend a pair of shoes", "", Vector3(1.5, 0.75, 0.75), Vector3(0, 1.0, 0.06), EYE, FOCUS)
	_station.field_of_view = 50.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	_job = pivot(Vector3(0, TOP, 0))
	for i: int in RomeStreetShoe.LEATHERS.size():
		var made := BowlingAssembly.new()
		var paint: String = RomeStreetShoe.LEATHERS[i][1]
		made.cylinder(0.034, 0.24, Vector3.ZERO, paint, Vector3(90, 0, 0), 16)
		made.cylinder(0.024, 0.245, Vector3.ZERO, "#1d1512 r0.9", Vector3(90, 0, 0), 14)
		made.cylinder(0.018, 0.25, Vector3.ZERO, paint, Vector3(90, 0, 0), 12)
		made.box(Vector3(0.07, 0.004, 0.24), Vector3(0.03, -0.032, 0), paint, Vector3(0, 0, 4))
		var hide_ := pivot(_hide_home(i))
		part(made.build(), Vector3.ZERO, hide_)
		_hides.append(hide_)
	_awl = pivot(Vector3(0.36, 0.835, 0.16))
	var awl := BowlingAssembly.new()
	awl.lathe([Vector2(0, 0.05), Vector2(0.006, 0.05), Vector2(0.014, 0.07), Vector2(0.017, 0.1), Vector2(0.012, 0.125), Vector2(0, 0.13)], Vector3.ZERO, "#7a4f2c r0.5")
	awl.lathe([Vector2(0, 0), Vector2(0.0022, 0.02), Vector2(0.003, 0.055), Vector2(0, 0.056)], Vector3.ZERO, "#9a9c9c r0.3 m0.7")
	part(awl.build(), Vector3.ZERO, _awl)
	_hammer = pivot(Vector3.ZERO)
	var hammer := BowlingAssembly.new() # It turns about the end of its handle, toward the player.
	hammer.tube([Vector3(0, 0, 0), Vector3(0, 0.004, -0.12), Vector3(0, 0, -0.25)], 0.011, "#8a6238 r0.6")
	hammer.lathe([Vector2(0, -0.045), Vector2(0.018, -0.045), Vector2(0.02, -0.035), Vector2(0.012, -0.015), Vector2(0.013, 0.02), Vector2(0.004, 0.05), Vector2(0, 0.05)], Vector3(0, 0, -0.25), "#5c5a57 r0.4 m0.7")
	part(hammer.build(), Vector3.ZERO, _hammer)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.0125
	torus.outer_radius = 0.0145
	torus.rings = 28
	torus.ring_segments = 6
	torus.material = Blocks.material("#ffd890 g1.2")
	_ring.mesh = torus
	_ring.hide()
	_job.add_child(_ring)
	_cue = words("A", 0.045, Vector3.ZERO, Color("ffe0a0"), "bold", _ring)
	_cue.rotation.x = -PI / 2.0
	_cue.outline_size = 14
	_cue.top_level = true
	_voice = Voice.add_to(self, Vector3(0.7, 1.6, -1.5), 0.0)
	_voice.earshot = 7.0
	_put_away()
	set_process(false)


## Starts on the pair in the player's hands, or the next one on the shelf.
func _begin() -> void:
	var rack := RomeStreetShoeRack.of(self)
	if pair < 0 and rack != null:
		var item := Hands.of(_station.player).item
		if item != null and String(item.id).begins_with("rome_shoes") and not bool(item.data.done):
			var held := int(item.data.pair)
			Hands.of(_station.player).discard()
			take(held)
		elif rack.next() >= 0:
			take(rack.next())
			Captions.say(self, "“" + rack.ticket(pair) + "”", 4.5)
		else:
			_station.say_hint("Every shoe in Rome is mended.  [Esc]  Leave")
			return
	_go(step)
	set_process(true)


func _finish() -> void:
	set_process(false)
	_ring.hide()
	if not _choices.is_empty():
		_choices = []
		Captions.offer(self, [])
	_put_away()
	if step == Step.DONE:
		_hand_over.call_deferred()


## Puts a pair on the bench.
func take(which: int) -> void:
	pair = which
	step = Step.PULL
	leather = 0
	pulled = 0.0
	punches.assign(range(HOLES).map(func(_i: int) -> float: return -9.0))
	stitches = []
	tacks.assign(range(TACKS).map(func(_i: int) -> float: return 0.0))
	struck = []
	RomeStreetShoeRack.of(self).move(which, RomeStreetShoeRack.At.BENCH)
	sound("rome_street_leather", _job.position, -10.0)
	_draw()


func _go(to: Step) -> void:
	step = to
	_put_away()
	_beat = 0.0
	_lift = 0.0
	_busy = 0.35
	match to:
		Step.PUNCH:
			_walk = 0.0
		Step.STITCH:
			_beat = -0.9
	if HINTS.has(to):
		_station.say_hint(HINTS[to])
	_draw()
	if to in [Step.CUT, Step.TACK] and pair >= 0 and _station.in_use():
		_ask()


func _process(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	_offered -= delta
	if not _choices.is_empty() and _offered < 0.0:
		_choices = []
		Captions.offer(self, [])
	match step:
		Step.PULL:
			_pull(delta)
		Step.CUT:
			for i: int in _hides.size():
				var home := _hide_home(i) + (Vector3(0, 0.05, 0.03) if i == leather else Vector3.ZERO)
				_hides[i].position = _hides[i].position.lerp(home, 1.0 - exp(-12.0 * delta))
		Step.PUNCH:
			_guide_awl(delta)
		Step.STITCH:
			_keep_time(delta)
		Step.TACK:
			_guide_hammer(delta)


func _press(event: InputEvent) -> void:
	var said := Captions.picked(event)
	if said >= 0 and said < _choices.size():
		answer(said)
		return
	if event.is_echo():
		return
	var side := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
	match step:
		Step.CUT:
			if side != 0:
				leather = posmod(leather + side, _hides.size())
				sound("rome_street_leather", _hides[leather].position, -16.0, 1.1)
				_draw()
				_station.say_hint("%s      %s" % [String(RomeStreetShoe.LEATHERS[leather][0]).capitalize(), HINTS[Step.CUT]])
			elif event.is_action_pressed(&"fire") and _busy <= 0.0:
				_cut()
		Step.PUNCH:
			if event.is_action_pressed(&"fire") and _busy <= 0.0:
				punch()
		Step.STITCH:
			if side != 0:
				stitch(side)


func _pull(delta: float) -> void:
	if _busy > 0.0 or not _station.is_held():
		pulled = move_toward(pulled, 0.0, delta * 0.4)
	else:
		if pulled == 0.0:
			sound("rome_street_peel", _job.position, -8.0)
		pulled += delta / 1.1
	_show_pull()
	if pulled >= 1.0:
		sound("rome_street_tap", _job.position, -8.0, 0.7)
		Captions.say(self, "It comes off in one piece. It was only one piece out of habit.")
		_go(Step.CUT)


func _show_pull() -> void:
	if _old != null:
		_old.transform = Transform3D(Basis(Vector3.BACK, pulled * 1.5), Vector3(-0.13, 0, 0))


func _cut() -> void:
	sound("rome_street_snip", _job.position, -8.0)
	_go(Step.PUNCH)


## The awl walks along the chalk line by itself. A press drives it in where it is.
func _guide_awl(delta: float) -> void:
	if _busy <= 0.0:
		_walk = fmod(_walk + delta / LAP * HOLES, float(HOLES))
	var at := _edge_at(_walk)
	var up := 0.012 if _busy <= 0.0 else 0.012 - sin(clampf(_busy / 0.22, 0.0, 1.0) * PI) * 0.022
	_awl.transform = Transform3D(Basis.from_euler(Vector3(0.45, 0, -0.25)), _job.position + RomeStreetShoe.on_bench(at, up))


func _edge_at(walk: float) -> Vector2:
	var whole := floori(walk)
	return _marks[whole % HOLES].lerp(_marks[(whole + 1) % HOLES], walk - whole)


## Punches a hole at the nearest mark that has none. Returns how far off it is, in marks.
func punch() -> float:
	var mark := roundi(_walk) % HOLES
	var off := _walk - roundf(_walk)
	_busy = 0.22
	if punches[mark] > -1.0:
		sound("rome_street_awl", _job.position, -16.0, 1.3)
		return 9.0
	punches[mark] = off
	sound("rome_street_awl", _job.position, -7.0, randf_range(0.95, 1.05))
	_draw()
	if punches.min() > -1.0:
		_go(Step.STITCH)
	return off


## Keeps the beat. The ring closes on the next hole, and the thread should be pulled as it does.
func _keep_time(delta: float) -> void:
	_beat += delta
	if _beat > BEAT * 0.5: # Missed. The hole waits for the next beat.
		_beat -= BEAT
	var next := stitches.size()
	if next >= HOLES:
		return
	_ring.show()
	_ring.position = RomeStreetShoe.on_bench(_hole(next), 0.013)
	_ring.scale = Vector3.ONE * (1.0 + absf(minf(_beat, 0.0)) / BEAT * 3.2)
	_cue.text = "A" if next % 2 == 0 else "D"
	_cue.global_position = _job.to_global(RomeStreetShoe.on_bench(_hole(next) * 1.75, 0.02))
	_cue.global_basis = global_basis * Basis(Vector3.RIGHT, -PI / 2.0)
	_ring.transparency = clampf(absf(_beat) / BEAT - 0.1, 0.0, 0.7)


## One pull of the thread. `side` is -1 for the left hand, and hands take turns.
func stitch(side: int) -> bool:
	var next := stitches.size()
	if next >= HOLES or _beat < -BEAT:
		return false
	var in_time := absf(_beat) < EARLY and side == (-1 if next % 2 == 0 else 1)
	stitches.append(1.0 if in_time else 0.3)
	sound("rome_street_thread", _job.position, -12.0, randf_range(0.95, 1.1))
	if in_time:
		sound("rome_street_pluck", _job.position, -7.0, pow(2.0, JIG[next] / 12.0))
	_beat -= BEAT
	if _beat < -BEAT * 1.4:
		_beat += BEAT
	_draw()
	if stitches.size() == HOLES:
		_ring.hide()
		if stitches.min() >= 1.0:
			Captions.say(self, "Fourteen stitches, all in time. There was a tune in it.")
		_go(Step.TACK)
	return in_time


func _guide_hammer(delta: float) -> void:
	var tack := struck.size()
	if tack >= TACKS:
		return
	if _swing > 0.0: # On its way down, and back.
		_swing -= delta / 0.28
	elif _busy <= 0.0 and _station.is_held():
		_lift = minf(_lift + delta / 0.85, 1.25)
	elif _lift > 0.05:
		strike(_lift)
	var at := RomeStreetShoe.on_bench(_tack_at(tack), 0.0)
	var up := _lift if _swing <= 0.0 else 0.0
	var tilt := 0.32 + up * 1.0 + (sin(up * 40.0) * 0.03 if up > 1.0 else 0.0)
	if _swing > 0.6:
		tilt = -0.02
	var arm := Basis(Vector3.RIGHT, tilt)
	_hammer.transform = Transform3D(arm, _job.position + at + Vector3(0, 0.055 + (1.0 - tacks[tack]) * 0.018, 0.25))


## One blow. A middling one is best: a small one needs another, and a wild one finds the thumb.
func strike(force: float) -> void:
	var tack := struck.size()
	_lift = 0.0
	_swing = 1.0
	_busy = 0.2
	sound("rome_street_hammer", _job.position, linear_to_db(clampf(force, 0.15, 1.0)) - 4.0, randf_range(0.96, 1.04))
	if force > 1.05:
		Captions.say(self, ["The thumb.", "The same thumb.", "It knows the way by now."].pick_random())
	tacks[tack] = minf(tacks[tack] + force * 1.35, 1.0)
	if tacks[tack] >= 0.98:
		struck.append(0.4 if force > 1.05 else 1.0 if force >= 0.6 else 0.75)
	_draw()
	if struck.size() == TACKS:
		_done()


func _tack_at(i: int) -> Vector2:
	return [Vector2(-0.016, -0.108), Vector2(0.016, -0.108), Vector2(0, -0.092), Vector2(-0.018, -0.076), Vector2(0.018, -0.076)][i]


## How good the work is, from 0 to 1.
func neatness() -> float:
	var off := 0.0
	for gap: float in punches:
		off += absf(gap)
	var tight := 0.0
	for one: float in stitches:
		tight += one
	var driven := 0.0
	for one: float in struck:
		driven += one
	return clampf((1.0 - off / HOLES * 2.4) * 0.35 + tight / HOLES * 0.45 + driven / TACKS * 0.2, 0.0, 1.0)


func _done() -> void:
	step = Step.DONE
	var neat := neatness()
	best = maxf(best, neat)
	var words_ := "Proper men might tread on this."
	if neat > 0.9:
		words_ = "A surgeon’s work. The shoe may outlive its owner. In this town, soon."
	elif neat < 0.35:
		words_ = "It has a sole again. Nobody said whose."
	elif neat < 0.6:
		words_ = "It will get them as far as the Capitol and back. Well, as far as the Capitol."
	Captions.say(self, words_, 4.5)
	_station.say_hint("[Esc]  Take them to the rail")
	await get_tree().create_timer(1.6, false).timeout
	if _station.in_use() and step == Step.DONE:
		_station.leave()


func _hand_over() -> void:
	var rack := RomeStreetShoeRack.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if rack == null or player == null or pair < 0:
		return
	rack.pairs[pair].leather = leather
	rack.pairs[pair].neat = neatness()
	var which := pair
	pair = -1
	step = Step.NONE
	_draw()
	rack.carry(which, true, player)
	Captions.say(self, "Hang them on the rail by the door.")


# --- Flavius and Marullus

## Rome's tribunes are put to silence once Caesar's images have been undressed.
func tribunes_are_gone() -> bool:
	var rome := Rome.of(self)
	return rome != null and bool(rome.memory.get("street_silenced", false))


func _ask() -> void:
	if tribunes_are_gone() or _voice.is_speaking():
		return
	var asked := ASKED[_asked % ASKED.size()]
	_asked += 1
	_voice.speak("rome_street/" + String(asked.line))
	_choices = asked.answers
	_offered = 14.0
	Captions.offer(self, _choices.map(func(one: Array) -> String: return one[0]))


## What the cobbler says back, counting from 0.
func answer(which: int) -> void:
	var chosen: Array = _choices[which]
	_choices = []
	Captions.offer(self, [])
	_voice.quiet()
	if not String(chosen[0]).begins_with("Keep"):
		Captions.say(self, chosen[0], 2.6)
		await get_tree().create_timer(1.8, false).timeout
	if is_inside_tree() and not tribunes_are_gone():
		_voice.speak("rome_street/" + String(chosen[1]))


# --- What is on the bench

func _hide_home(i: int) -> Vector3:
	return Vector3(-0.21 + i * 0.14, 0.84, -0.24)


func _put_away() -> void:
	_awl.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.1, 0.7, 0)), Vector3(0.38, 0.818, 0.2))
	_hammer.transform = Transform3D(Basis.from_euler(Vector3(0.12, -0.5, PI / 2.0)), Vector3(-0.42, 0.823, 0.3))
	for i: int in _hides.size():
		_hides[i].position = _hide_home(i)
	_ring.hide()


## Where a hole ended up, which may be off its mark.
func _hole(i: int) -> Vector2:
	return _edge_at(fposmod(i + maxf(punches[i], -1.0), HOLES)) if punches[i] > -1.0 else _marks[i]


func _draw() -> void:
	for old: Node in [_old, _new, _work]:
		if old != null:
			old.queue_free()
	_old = null
	_new = null
	_work = null
	for old: Node in _job.get_children():
		if old != _ring:
			old.queue_free()
	if pair < 0 or step == Step.NONE:
		return
	var under := RomeStreetShoe.upper(pair, "", 1.0, true)
	under.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(-1, 0, 0)), Vector3(0, 0.0, 0))
	_job.add_child(under)
	var insole := RomeStreetShoe.flat("#c0a070 r0.9", 0.004, 0.96)
	insole.position.y = -0.004
	_job.add_child(insole)
	if step == Step.PULL:
		_old = pivot(Vector3(-0.13, 0, 0), _job)
		var sole := RomeStreetShoe.flat(RomeStreetShoeRack.OLD_SOLE, 0.007)
		sole.position.x = 0.13
		_old.add_child(sole)
		var wear := BowlingAssembly.new() # Worn right through, in the usual places.
		wear.ball(Vector3(0.058, 0.002, 0.044), Vector3(0.2, 0.0075, 0.004), "#c0a070 r0.9")
		wear.ball(Vector3(0.03, 0.002, 0.026), Vector3(0.182, 0.0078, 0.018), "#c0a070 r0.9")
		wear.ball(Vector3(0.036, 0.002, 0.024), Vector3(0.03, 0.0075, -0.008), "#1a120d r1")
		for i: int in 9:
			wear.cylinder(0.0024, 0.002, Vector3(0.02 + 0.027 * i, 0.0075, 0.027 * sin(i * 1.9)), "#6d6a66 r0.4 m0.7", Vector3.ZERO, 7)
		part(wear.build(), Vector3.ZERO, _old)
		_show_pull()
		return
	var paint: String = RomeStreetShoe.LEATHERS[leather][1]
	_new = RomeStreetShoe.flat(paint, 0.009, 1.18 if step == Step.CUT else 1.0)
	_job.add_child(_new)
	var made := BowlingAssembly.new()
	var points := RomeStreetShoe.edge(HOLES * 4, 0.0095)
	if step in [Step.CUT, Step.PUNCH]:
		for i: int in points.size():
			made.box(Vector3(0.0055, 0.0008, 0.0014), RomeStreetShoe.on_bench(points[i], 0.0094), "#cfc4ae r1", Vector3(0, rad_to_deg(-(points[(i + 1) % points.size()] - points[i]).angle() + PI / 2.0), 0))
	if step == Step.PUNCH:
		for i: int in HOLES:
			if punches[i] < -1.0:
				made.cylinder(0.0036, 0.001, RomeStreetShoe.on_bench(_marks[i], 0.0098), "#f4ecd8 r1", Vector3.ZERO, 10)
	if step >= Step.PUNCH:
		for i: int in HOLES:
			if punches[i] > -1.0:
				made.cylinder(0.0024, 0.0012, RomeStreetShoe.on_bench(_hole(i), 0.0092), "#120c09 r1", Vector3.ZERO, 8)
	for i: int in stitches.size():
		var from := RomeStreetShoe.on_bench(_hole(i), 0.0095)
		var to := RomeStreetShoe.on_bench(_hole((i + 1) % HOLES), 0.0095)
		var tight := stitches[i] >= 1.0
		var middle := (from + to) / 2.0 + (Vector3(0, 0.0015, 0) if tight else Vector3(0.0, 0.006, 0.0) + (to - from).cross(Vector3.UP).normalized() * 0.007)
		made.tube([from, middle, to], 0.0016, "#e6d9b4 r0.8", 5)
	if step >= Step.TACK:
		for i: int in TACKS:
			var out := (1.0 - tacks[i]) * 0.018
			var at := RomeStreetShoe.on_bench(_tack_at(i), 0.009 + out)
			made.ball(Vector3(0.0085, 0.004, 0.0085), at, "#a8894e r0.35 m0.8", Vector3.ZERO, 8)
			if out > 0.002:
				made.cylinder(0.0011, out, at - Vector3(0, out / 2.0, 0), "#a8894e r0.35 m0.8", Vector3.ZERO, 5)
	if made != null:
		_work = pivot(Vector3.ZERO, _job)
		part(made.build(), Vector3.ZERO, _work)
	Blocks.light_from_probes(_job)


func capture() -> Dictionary:
	return {"pair": pair, "step": step, "leather": leather, "punches": punches, "stitches": stitches, "tacks": tacks, "struck": struck, "best": best, "asked": _asked}


func restore(state: Dictionary) -> void:
	pair = int(state.get("pair", -1))
	step = int(state.get("step", 0)) as Step
	leather = int(state.get("leather", 0))
	best = float(state.get("best", 0.0))
	_asked = int(state.get("asked", 0))
	for name_: String in ["punches", "stitches", "tacks", "struck"]:
		(get(name_) as Array[float]).assign((state.get(name_, []) as Array).map(func(one: Variant) -> float: return float(one)))
	if step in [Step.NONE, Step.DONE] or punches.size() != HOLES or tacks.size() != TACKS:
		pair = -1
		step = Step.NONE
	_draw()
	FloorManager.when_complete(_settle)


func _settle() -> void:
	var rack := RomeStreetShoeRack.of(self) if is_inside_tree() else null
	if rack != null:
		rack.settle(pair)
