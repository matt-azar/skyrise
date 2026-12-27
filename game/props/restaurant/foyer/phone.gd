class_name RestFoyerPhone
extends Prop
## The candlestick telephone on Anselme's stand. Three parties ring for a table
## while the player seats the evening, and Anselme once when there is news. After one
## round of ringing they wait on the line until somebody picks up.

## It began to ring, or stopped.
signal rang

const GROUP := &"rest_foyer_phone"
const CALLERS: Array[String] = ["colonel", "blanc", "finch"]
const HEARD := 7.5 # Meters. News waits until there is somebody to hear it.
const RINGS := 4

## Parties whose call was taken.
var answered: Array[String] = []
## News that Anselme has not told yet: "plan" or "star".
var waiting: Array[String] = []
## Whoever has had a round of ringing, and only waits now.
var rung: Array[String] = []
## Somebody is at the plan.
var seating := false

var _voice: Voice
var _receiver: Node3D
var _handle: Interactable
var _next := 6.0
var _rings_left := 0
var _ringing := 0.0
var _lifted := false


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_receiver = pivot(Vector3(-0.036, 0.185, 0.0))
	lathe([Vector2(0, -0.075), Vector2(0.012, -0.072), Vector2(0.014, 0.03), Vector2(0.02, 0.045), Vector2(0.03, 0.06), Vector2(0.03, 0.068), Vector2(0, 0.07)], Vector3.ZERO, "#1d1a18 r0.35", _receiver)
	lathe([Vector2(0.0135, -0.01), Vector2(0.0145, -0.008), Vector2(0.0145, 0.002), Vector2(0.0135, 0.004)], Vector3.ZERO, "#b99a55 r0.28 m0.9", _receiver)
	tube([Vector3(0, 0.185, 0), Vector3(-0.02, 0.19, 0), Vector3(-0.036, 0.176, 0.014)], 0.003, "#b99a55 r0.28 m0.9")
	tube([Vector3(-0.036, 0.11, 0), Vector3(-0.06, 0.03, 0.02), Vector3(-0.09, 0.006, 0.0), Vector3(-0.09, 0.004, -0.08), Vector3(-0.04, 0.004, -0.13)], 0.0028, "#3a2418 r0.9")
	_voice = Voice.add_to(self, Vector3(0, 0.24, 0), -4.0)
	_voice.said.connect(func(_id: String) -> void: _hang_up())
	_handle = handle("", Vector3(0.18, 0.32, 0.18), Vector3(0, 0.15, 0), answer)
	HotelPaper.every(self, 0.5, _wait)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				expect("star"))
	_name_it()
	Blocks.light_from_probes(self)


func capture() -> Dictionary:
	return {"answered": answered, "waiting": waiting, "rung": rung}


func restore(state: Dictionary) -> void:
	answered.assign(state.get("answered", []))
	waiting.assign(state.get("waiting", []))
	rung.assign(state.get("rung", []))
	_name_it()


## Whoever wants to speak next, or "".
func caller() -> String:
	if not waiting.is_empty():
		return waiting[0]
	for id: String in CALLERS:
		if not answered.has(id):
			return id
	return ""


func is_ringing() -> bool:
	return _ringing > 0.0


func expect(news: String) -> void:
	if not waiting.has(news):
		waiting.append(news)
	_next = 3.0


## Somebody sits down to the plan, or leaves it. The parties ring while they are there.
func seat(now: bool) -> void:
	seating = now
	if now:
		_next = 2.0
		for id: String in CALLERS:
			rung.erase(id)
	elif CALLERS.has(caller()):
		_rings_left = 0


func _wait() -> void:
	if _ringing > 0.0:
		_ringing -= 0.5
		if _ringing <= 0.0:
			_name_it()
			rang.emit()
	if _lifted or (_rings_left <= 0 and not _may_ring()):
		return
	_next -= 0.5
	if _next > 0.0:
		return
	if _rings_left <= 0:
		_rings_left = RINGS
		rung.append(caller())
	_rings_left -= 1
	_next = 4.0
	_ringing = 3.5
	sound("hotel_ring", Vector3(0, 0.1, 0), -9.0)
	_name_it()
	rang.emit()
	var shake := create_tween()
	for i: int in 8:
		shake.tween_property(_receiver, "rotation:z", 0.05 * (1 if i % 2 == 0 else -1), 0.05)
	shake.tween_property(_receiver, "rotation:z", 0.0, 0.05)


func _may_ring() -> bool:
	var who := caller()
	if who.is_empty() or rung.has(who):
		return false
	return seating if CALLERS.has(who) else HotelPaper.is_near(self, HEARD)


func answer(_player: Player) -> void:
	if _lifted:
		_voice.quiet()
		_hang_up()
		return
	_lifted = true
	_ringing = 0.0
	_rings_left = 0
	rang.emit()
	sound("hotel_receiver_up", Vector3(0, 0.2, 0), -6.0)
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(_receiver, "transform", Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.09, 0.27, 0.05)), 0.3)
	var who := caller()
	if who.is_empty():
		Captions.say(self, "There is only a hum on the line.", 3.0)
		_name_it()
		await get_tree().create_timer(3.0, false).timeout
		if _lifted and not _voice.is_speaking():
			_hang_up()
		return
	if CALLERS.has(who):
		answered.append(who)
		_voice.speak("restaurant_foyer/call_" + who)
		var restaurant := Personne.of(self)
		if restaurant != null:
			restaurant.tell(&"reservation", {"party": who})
	else:
		waiting.erase(who)
		_voice.speak("restaurant_foyer/anselme_" + who)
	_name_it()


func _hang_up() -> void:
	if not _lifted:
		return
	_lifted = false
	_next = 5.0
	rang.emit()
	sound("hotel_receiver_down", Vector3(0, 0.2, 0), -6.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.IDENTITY, Vector3(-0.036, 0.185, 0)), 0.25).set_trans(Tween.TRANS_SINE)
	_name_it()


func _name_it() -> void:
	_handle.prompt = "Hang up" if _lifted else "Answer the telephone" if _ringing > 0.0 else "Pick up the telephone"
