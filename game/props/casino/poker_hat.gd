class_name CasinoPokerHat
extends CasinoPokerCardTable
## Pitching cards into a top hat, as dealers do between shifts. The pack stands on a
## pedestal and the hat lies upside down on the carpet ahead of it.

const HAT := Vector3(0, 0.0, -3.1)
const MOUTH := 0.15 ## The radius a card's middle must pass through.
const RIM := 0.24
const HAND := Vector3(0.12, 1.15, 0.0)
const PACK := 13
const GRAVITY := 2.6 # Cards float.
const DRIFT := 0.35
const STEP := 1.0 / 120.0

var thrown := 0
var landed := 0
var best := 0
var aim := 0.0 ## Radians, to the right.
var power := 0.0
var flying: HotelPlayingCard

var _speed := Vector3.ZERO
var _spin := 0.0
var _curl := 0.0
var _left := 0.0
var _cards: Array[HotelPlayingCard] = []
var _arrow: MeshInstance3D
var _last_pitch: MeshInstance3D ## Where the arrow ended for the last card.
var _slate: Label3D
var _holding := false


func _ready() -> void:
	_dice.randomize()
	var hat := pivot(HAT)
	lathe([Vector2(0.0001, 0.004), Vector2(0.125, 0.004), Vector2(0.14, RIM - 0.01), Vector2(0.2, RIM), Vector2(0.2, RIM + 0.006), Vector2(0.137, RIM + 0.004), Vector2(0.12, 0.02), Vector2(0.0001, 0.02)], Vector3.ZERO, "#15131a r0.5", hat)
	cylinder(0.1415, 0.035, Vector3(0, RIM - 0.04, 0), "#8e2630 r0.5", hat)
	_arrow = box(Vector3(0.012, 0.003, 0.24), Vector3(0, 0.955, -0.1), "#ffb23a g1.6")
	_arrow.visible = false
	_last_pitch = box(Vector3(0.07, 0.003, 0.007), Vector3.ZERO, "#fff0cf g1.2")
	_last_pitch.visible = false
	_slate = words("", 0.05, Vector3(0, 0.62, 0.156), Color("ffe2a4"), "sign")
	sit_down("Pitch cards into the hat", Vector3(0.46, 0.4, 0.4), Vector3(0, 0.9, 0.02), Vector3(0, 1.62, 0.62), Vector3(0, 0.55, -2.2), 58.0)
	_station.pressed.disconnect(_look_about)
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void:
		_arrow.visible = false
		_last_pitch.visible = false
		_holding = false
		if flying == null:
			set_process(false))
	set_process(false)
	remember()
	_write()


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))
	_write()


## Lets a card go. `push` from 0 to 1 is how hard.
func pitch(push: float) -> void:
	if flying != null:
		return
	if thrown >= PACK:
		_gather_up()
	thrown += 1
	flying = new_card(_dice.randi_range(0, 51), HAND)
	_cards.append(flying)
	var way := Vector3(sin(aim), 0, -cos(aim))
	# At 0.62 a straight card comes down in the hat.
	_speed = way * (1.476 + push * 1.7) + Vector3.UP * 0.85
	_spin = 16.0
	_left = 0.0
	_curl = _dice.randf_range(-1.0, 1.0) * DRIFT * 0.22
	sound("casino_poker_flick", HAND, -8.0, _dice.randf_range(0.92, 1.08))
	set_process(true)


func _sit() -> void:
	set_process(true)
	_arrow.visible = true
	power = 0.0
	_hint()


func _hint() -> void:
	if _station.in_use():
		_station.say_hint("[A] [D]  Aim      Hold [Space] and let go  Pitch      %d of %d in the hat" % [landed, thrown])


func _process(delta: float) -> void:
	if _station.in_use():
		aim = clampf(aim + _station.stick().x * delta * 0.22, -0.3, 0.3)
		if _station.is_held() and flying == null:
			_holding = true
			power = move_toward(power, 1.0, delta * 0.5)
		elif _holding:
			_holding = false
			_last_pitch.position = Vector3(0, 0.955, -0.1) + Vector3(sin(aim), 0, -cos(aim)) * 0.12 * _length()
			_last_pitch.rotation.y = -aim
			_last_pitch.visible = true
			pitch(power)
			power = 0.0
		_arrow.rotation.y = -aim
		_arrow.scale.z = _length()
	if flying != null:
		_left += delta
		while _left >= STEP and flying != null: # Even steps, so a slow computer throws as well as a fast one.
			_left -= STEP
			_fly(STEP)
	elif not _station.in_use():
		set_process(false)


## How long the arrow is drawn.
func _length() -> float:
	return 0.35 + power * 1.6


func _fly(delta: float) -> void:
	var before := flying.position
	_speed.y -= GRAVITY * delta
	_speed.x += _curl * delta
	flying.position += _speed * delta
	flying.rotation = Vector3(0.12, flying.rotation.y + _spin * delta, 0.1)
	var now := flying.position
	var in_mouth := Vector2(now.x - HAT.x, now.z - HAT.z).length() < MOUTH
	if before.y >= RIM and now.y < RIM and in_mouth:
		_land(true)
	elif now.y < RIM and now.y > 0.05 and Vector2(now.x - HAT.x, now.z - HAT.z).length() < 0.15 and not in_mouth:
		_speed = Vector3(_speed.x * -0.3, 0.2, _speed.z * -0.3) # Off the side.
		sound("hotel_card", now, -8.0, 0.8)
		flying.position = before
	elif now.y < 0.012 or now.z < -4.4:
		_land(false)


func _land(inside: bool) -> void:
	var card := flying
	flying = null
	card.position.y = 0.03 + landed * 0.009 if inside else 0.006 + thrown * 0.0004
	card.rotation = Vector3(0.0, card.rotation.y, 0.0 if thrown % 3 > 0 else PI)
	if inside:
		landed += 1
		card.position = Vector3(lerpf(HAT.x, card.position.x, 0.3), card.position.y, lerpf(HAT.z, card.position.z, 0.3))
		sound("casino_poker_hat", HAT + Vector3.UP * 0.2, -4.0, 1.0 + landed * 0.03)
	else:
		sound("hotel_card", card.position, -12.0)
	if thrown >= PACK:
		var line := "%d of %d in the hat." % [landed, PACK]
		if landed > best:
			line += " Your best."
		best = maxi(best, landed)
		if landed >= 10:
			call_out("hat", true)
		else:
			Captions.say(self, line, 3.5)
	_write()
	_hint()


## The pack comes back by itself for the next round.
func _gather_up() -> void:
	for card: HotelPlayingCard in _cards:
		card.slide(HAND - Vector3(0, 0.2, 0), false, 0.0, 0.0, true)
		get_tree().create_timer(0.5, false).timeout.connect(card.queue_free)
	_cards.clear()
	thrown = 0
	landed = 0


func _write() -> void:
	_slate.text = "BEST\n%d" % best
