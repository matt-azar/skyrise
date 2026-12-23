extends Prop
## A house phone. Each number rings somewhere on these two floors, and if there
## is a phone in that room, it can be heard ringing.

const GROUP := &"aq_phones"
## Number, what the card by the phone says, and what is heard the first time and after.
const NUMBERS: Array[Array] = [
	["keepers", "Keepers", ["keepers", "keepers_2"]],
	["pumps", "Pump room", ["pumps", "pumps_2"]],
	["tickets", "Tickets", ["tickets", "tickets_2"]],
	["well", "The Well", ["well", "well_2"]],
	["ten", "10", ["ten"]],
]
const CRADLE := Vector3(0, 1.605, 0.085)

## Which room this phone is in: "keepers", "pumps" or something else.
@export var room := "keepers"

var calls: Dictionary = {}

var _station: PropStation
var _handset: Node3D
var _dial: Node3D
var _voice: Voice
var _call := 0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_handset = pivot(CRADLE)
	part(KeepersKit.join([
		[KeepersKit.tube([Vector3(-0.082, 0.0, 0), Vector3(-0.068, 0.012, 0), Vector3(-0.045, 0.019, 0), Vector3(0, 0.022, 0), Vector3(0.045, 0.019, 0), Vector3(0.068, 0.012, 0), Vector3(0.082, 0.0, 0)], 0.0125, "#d8d2bf r0.4", 12), Vector3.ZERO],
		[KeepersKit.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.028, 0.008), Vector2(0.02, 0.024), Vector2(0, 0.028)], "#d8d2bf r0.4", 20), Vector3(-0.082, -0.022, 0)],
		[KeepersKit.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.028, 0.008), Vector2(0.02, 0.024), Vector2(0, 0.028)], "#d8d2bf r0.4", 20), Vector3(0.082, -0.022, 0)],
	]), Vector3.ZERO, _handset)
	_dial = pivot(Vector3(0, 1.365, 0.0955))
	var wheel: Array[Array] = [
		[KeepersKit.lathe([Vector2(0, 0.004), Vector2(0.026, 0.004), Vector2(0.027, 0.0)], "#efe9d8 r0.4", 24), KeepersKit.turned(Vector3(90, 0, 0))],
		[KeepersKit.lathe([Vector2(0.03, 0), Vector2(0.03, 0.003), Vector2(0.064, 0.003), Vector2(0.066, 0)], "aq_brass", 36), KeepersKit.turned(Vector3(90, 0, 0))],
	]
	for i: int in 10:
		var angle := 0.6 + i * 0.52
		wheel.append([Blocks.cylinder_mesh(Vector3(0.019, 0.002, 0.019), "#14110d r0.6"), KeepersKit.turned(Vector3(90, 0, 0), Vector3(cos(angle) * 0.048, sin(angle) * 0.048, 0.0035))])
	part(KeepersKit.join(wheel), Vector3.ZERO, _dial)
	var card := rounded(Vector3(0.17, 0.115, 0.004), 0.001, Vector3(0.23, 1.42, 0.004), "#ece6d4 r0.7")
	card.name = "Card"
	for i: int in NUMBERS.size():
		var line := words("%d  %s" % [i + 1, NUMBERS[i][1]], 0.017 if i < 4 else 0.026, Vector3(0.155, 1.462 - i * 0.021, 0.0065), Color("2a2622") if i < 4 else Color("8a2f3a"), "typed" if i < 4 else "hand")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_voice = Voice.add_to(self, CRADLE)
	_voice.earshot = 3.0
	_station = station("Pick up the phone", "", Vector3(0.3, 0.46, 0.2), Vector3(0, 1.43, 0.08), Vector3(0.09, 1.47, 0.52), Vector3(0.08, 1.42, 0))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < NUMBERS.size():
			dial(which))


func _pick_up() -> void:
	sound("click", CRADLE, -8.0, 0.7)
	create_tween().tween_property(_handset, "transform", Transform3D(Basis.from_euler(Vector3(0.2, 0.3, 1.25)), CRADLE + Vector3(-0.2, -0.1, 0.16)), 0.3).set_trans(Tween.TRANS_SINE)
	Captions.offer(self, NUMBERS.map(func(number: Array) -> String: return number[1]))


func _hang_up() -> void:
	_call += 1
	if not is_inside_tree():
		return
	Captions.offer(self, [])
	_voice.quiet()
	sound("click", CRADLE, -6.0, 0.6)
	create_tween().tween_property(_handset, "transform", Transform3D(Basis.IDENTITY, CRADLE), 0.25).set_trans(Tween.TRANS_SINE)


func dial(which: int) -> void:
	_call += 1
	var this_call := _call
	_voice.quiet()
	var number: Array = NUMBERS[which]
	Captions.offer(self, NUMBERS.map(func(other: Array) -> String: return other[1]))
	sound("aquarium_dial", CRADLE, -8.0)
	var spin := create_tween()
	spin.tween_property(_dial, "rotation:z", -0.9 - which * 0.5, 0.3)
	spin.tween_property(_dial, "rotation:z", 0.0, 0.7)
	await get_tree().create_timer(1.3, false).timeout
	if _call != this_call:
		return
	if number[0] == room:
		_voice.speak("aquarium_keepers/busy")
		return
	if number[0] != "well": # That one is picked up at once.
		sound("aquarium_ringing", CRADLE, -14.0)
		for phone: Node in get_tree().get_nodes_in_group(GROUP):
			if phone != self and phone.get(&"room") == number[0]:
				(phone as Prop).sound("aquarium_phone_bell", CRADLE)
		await get_tree().create_timer(3.4, false).timeout
		if _call != this_call:
			return
	var lines: Array = number[2]
	var before := int(calls.get(number[0], 0))
	calls[number[0]] = before + 1
	_voice.speak("aquarium_keepers/" + String(lines[before % lines.size()]))
	fact("aquarium_call_" + String(number[0]))


func capture() -> Variant:
	return calls


func restore(state: Variant) -> void:
	calls = (state as Dictionary).duplicate()
