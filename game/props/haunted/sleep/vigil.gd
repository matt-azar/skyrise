class_name HauntedVigil
extends HauntedSleep
## The visitor's chair. Sit in it with the clock going and nearly at the hour,
## and Adelaide Merrow comes to sit in the other one. She talks, the light goes
## down, the clock strikes, and she is at rest. Getting up early only makes her
## sigh. It can always be started again.

const NEAR := 15.0 ## Minutes before the hour that are near enough.
const GAP := 1.7
const LINES: Array[String] = ["vigil_1", "vigil_2", "vigil_3", "vigil_4", "vigil_5", "vigil_6", "vigil_7", "vigil_8"]

enum { EMPTY, TALKING, STRIKING, LEAVING }

var stage := EMPTY

var _seat: Seat
var _voice: Voice
var _shade: HauntedSleepShade
var _next := 0
var _wait := 0.0
var _spent := 0.0
var _whole := 60.0
var _from := 0.0
var _to := 0.0
var _broken_off := 0


func _ready() -> void:
	_seat = find_children("*", "Seat", true, false)[0] as Seat
	_seat.used.connect(_on_sat)
	_shade = HauntedSleepShade.over(self, Color(0.01, 0.012, 0.03))
	set_process(false)


func clock() -> HauntedSleepClock:
	return get_tree().get_first_node_in_group(HauntedSleepClock.GROUP) as HauntedSleepClock


func her_chair() -> HauntedHerChair:
	return get_tree().get_first_node_in_group(HauntedHerChair.GROUP) as HauntedHerChair


func _on_sat(_player: Player) -> void:
	var home := house()
	var time := clock()
	if home == null or time == null or stage != EMPTY:
		return
	if home.is_rested("adelaide"):
		Captions.say(self, "The other chair is empty. It is a comfortable sort of empty.")
	elif not time.going:
		Captions.say(self, "A chair drawn up to face another chair. Nothing ticks. The clock on the mantel has stopped.")
	elif time.minutes_left() > NEAR:
		Captions.say(self, "The other chair creaks, and thinks better of it. The hour is a long way off.")
	else:
		_begin(time)


func _begin(time: HauntedSleepClock) -> void:
	stage = TALKING
	_next = 0
	_spent = 0.0
	_wait = 2.0
	_from = time.hour
	_to = floorf(time.hour) + 1.0
	time.held = true
	_voice = her_chair().voice()
	_whole = _wait
	for line: String in LINES:
		_whole += GAP + _length(line)
	house().tell(&"vigil")
	house().gutter(global_position, 7.0, 3.0)
	_shade.to(0.46, 16.0)
	get_tree().call_group(HauntedSleepFire.GROUP, &"burn_low", true)
	her_chair().come(_whole * 0.6)
	set_process(true)


## Runs from sitting down until she has gone.
func _process(delta: float) -> void:
	var time := clock()
	if stage != LEAVING and _seat.sitter == null:
		_break_off(time)
		return
	if stage != TALKING:
		return
	_spent += delta
	time.set_hour(lerpf(_from, _to, minf(_spent / _whole, 0.999)))
	if _voice.is_speaking():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _next < LINES.size():
		_voice.speak(VOICES + ("again" if _next == 0 and _broken_off > 0 else LINES[_next]))
		_next += 1
		_wait = GAP
	else:
		_strike(time)


func _strike(time: HauntedSleepClock) -> void:
	stage = STRIKING
	time.set_hour(_to)
	time.strike()
	await time.struck
	if stage != STRIKING:
		return
	stage = LEAVING
	_voice.speak(VOICES + "goodbye")
	house().rest("adelaide")
	her_chair().go(7.0)
	_shade.to(0.0, 8.0)
	time.held = false
	get_tree().call_group(HauntedSleepFire.GROUP, &"burn_low", false)
	stage = EMPTY
	set_process(false)


func _break_off(time: HauntedSleepClock) -> void:
	stage = EMPTY
	set_process(false)
	_broken_off += 1
	_voice.quiet()
	her_chair().go(1.6)
	Sounds.play(her_chair(), A + "sigh", Vector3(0, 1.1, 0), -4.0)
	_shade.to(0.0, 2.5)
	get_tree().call_group(HauntedSleepFire.GROUP, &"burn_low", false)
	time.held = false
	time.set_hour(_from) # She can wait. She has had practice.


func _length(line: String) -> float:
	var path := Voice.RECORDINGS + VOICES + line + ".ogg"
	return (load(path) as AudioStream).get_length() + 0.3 if ResourceLoader.exists(path) else 6.0
