class_name HauntedTimeClock
extends Prop
## The staff's time clock. Punch a card to see how its owner keeps hours. The
## last card has a name on it already. The origin is the case's middle.

const SLOT := Vector3(0, -0.12, 0.225)
const DIAL := Vector3(0, 0.11, 0.216)

var punched := 0

var _cards: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _hour: Node3D
var _minute: Node3D
var _count: Label3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 12:
		var way := Vector2.UP.rotated(TAU * i / 12.0) * -0.115
		words(str((i + 11) % 12 + 1), 0.024, DIAL + Vector3(-way.x, way.y, 0), Color("1c1410"), "serif_bold")
	_minute = pivot(DIAL + Vector3(0, 0, 0.004))
	box(Vector3(0.006, 0.11, 0.002), Vector3(0, 0.045, 0), "#15100c r0.5", _minute)
	_hour = pivot(DIAL + Vector3(0, 0, 0.002))
	box(Vector3(0.01, 0.075, 0.002), Vector3(0, 0.03, 0), "#15100c r0.5", _hour)
	words("IN                OUT", 0.024, Vector3(0, -0.24, 0.204), Color("c9a45c"), "deco")
	var staff: Array = HauntedService.data().staff
	for i: int in staff.size():
		var at := Vector3(0.46 + (i % 2) * 0.2, 0.13 - (i / 2) * 0.19, 0.045)
		var card := pivot(at)
		box(Vector3(0.12, 0.17, 0.002), Vector3.ZERO, "#dccfa8 r0.9", card)
		words(staff[i][0] if i < 5 else "YOU", (0.0145 if String(staff[i][0]).length() < 13 else 0.0115) if i < 5 else 0.026, Vector3(0, 0.068, 0.0015), Color("2a1c14"), "typed" if i < 5 else "hand", card)
		for row: int in 6:
			box(Vector3(0.1, 0.0012, 0.0004), Vector3(0, 0.045 - row * 0.02, 0.0012), "#8a7a5c r0.9", card)
		if i < 5:
			words("7:00   6:0%d\n7:01   6:00\n6:59       \n7:00       " % i, 0.0125, Vector3(0, 0.012, 0.0014), Color("5a2030"), "typed", card)
		else:
			_count = words("", 0.0125, Vector3(0, 0.035, 0.0014), Color("5a2030"), "typed", card)
			_count.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_cards.append(card)
		_homes.append(at)
		handle("Punch %s" % ("your card" if i == 5 else "%s's card" % staff[i][0]), Vector3(0.17, 0.17, 0.06), at + Vector3(0, 0.02, 0), func(_by: Player) -> void: punch(i))
	var tick := Timer.new()
	tick.wait_time = 5.0
	tick.autostart = true
	tick.timeout.connect(_set_hands)
	add_child(tick)
	var late := Timer.new() # They still keep their hours.
	late.wait_time = 95.0
	late.autostart = true
	late.timeout.connect(_somebody)
	add_child(late)
	_set_hands()
	_show()


func _set_hands() -> void:
	var now := Time.get_time_dict_from_system()
	_minute.rotation.z = -TAU * now.minute / 60.0
	_hour.rotation.z = -TAU * (int(now.hour) % 12 + now.minute / 60.0) / 12.0


static func _clock_time() -> String:
	var now := Time.get_time_dict_from_system()
	return "%d:%02d %s" % [(int(now.hour) + 11) % 12 + 1, now.minute, "AM" if now.hour < 12 else "PM"]


func punch(i: int) -> void:
	if _busy:
		return
	_busy = true
	var card := _cards[i]
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(card, ^"position", SLOT + Vector3(0, 0.12, 0.03), 0.4)
	tween.tween_property(card, ^"position", SLOT + Vector3(0, 0.03, 0.0), 0.15)
	tween.tween_callback(func() -> void:
		sound("haunted_trade_punch", SLOT, -5.0)
		if i == 5:
			punched += 1
			_show()
			Captions.say(self, "In, %s. Welcome to the firm." % _clock_time() if punched == 1 else "Out, %s. See you tomorrow." % _clock_time() if punched % 2 == 0 else "In, %s." % _clock_time())
		else:
			Captions.say(self, HauntedService.data().staff[i][1]))
	tween.tween_interval(0.35)
	tween.tween_property(card, ^"position", SLOT + Vector3(0, 0.12, 0.03), 0.15)
	tween.tween_property(card, ^"position", _homes[i], 0.4)
	tween.tween_callback(func() -> void: _busy = false)


func _somebody() -> void:
	var house := HauntedHouse.of(self)
	if house == null or _busy or house.is_at_peace() or not house.player_place() in ["chapel", "kitchen", "pantry", "back_hall"] or house.is_watched(global_position):
		return
	sound("haunted_trade_punch", SLOT, -10.0, 0.95)
	var card := _cards[randi() % 5]
	card.rotation.z = randf_range(-0.08, 0.08) # Not quite how it was.


func _show() -> void:
	var lines := PackedStringArray()
	for i: int in range(maxi(punched - 8, 0), punched):
		lines.append(("IN " if i % 2 == 0 else "OUT") + "  shift %d" % (i / 2 + 1))
	_count.text = "\n".join(lines.slice(-5))


func capture() -> Variant:
	return punched


func restore(state: Variant) -> void:
	punched = int(state)
	_show()
