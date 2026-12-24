extends Prop
## The wooden actor. The player chooses what it wears, and it is whoever that makes it.
## The right set says a line.

const S := "rome_tiring_"
const HINT := "[W] [S]  Head, body or hand      [A] [D]  Try another      [Space]  Send it on      [Esc]  Leave"
const HEADS: Array[String] = ["", "felt", "veil", "hood", "laurel", "feather", "helmet"]
const BODIES: Array[String] = ["", "mustard", "green", "sacking", "gauze", "crimson", "blue", "citizen", "toga"]
const HANDS: Array[String] = ["", "dagger", "knife", "staff", "verses", "book", "lute"]
const SLOTS: Array[String] = ["Head", "Body", "Hand"]
const HAND_NAMES: Dictionary[String, String] = {"": "nothing", "dagger": "a dagger", "knife": "a penknife", "staff": "a staff", "verses": "bad verses", "book": "a book", "lute": "a lute"}
## Who it is: head, body, hand, the name on the tablet, and the line.
const PARTS: Array[Array] = [
	["felt", "mustard", "dagger", "CASCA", "rome_tiring_3/3_1_4"],
	["veil", "green", "knife", "PORTIA", "rome_tiring_2/2_4_3"],
	["hood", "sacking", "staff", "SOOTHSAYER", "rome_tiring_1/1_2_1"],
	["laurel", "gauze", "", "CAESAR'S GHOST", "rome_tiring_4/4_3_6"],
	["laurel", "crimson", "", "CAESAR", "rome_tiring_2/2_2_4"],
	["feather", "citizen", "verses", "CINNA THE POET", "rome_tiring_3/3_3_6"],
	["", "blue", "book", "BRUTUS", "rome_tiring/leaf"],
	["", "citizen", "lute", "LUCIUS", "rome_tiring/strings"],
]
const WRONG: Array[String] = ["Nobody in the play. Possibly Lepidus.", "It waits to be told what it wants, and so does the front row.", "The crowd, perhaps. The crowd is anybody.", "One thing is right, and it is not enough to go on with.", "It has the look of somebody who was cut."]

var chosen: Array[int] = [0, 0, 0]
var slot := 0
var known: Dictionary = {}

var _station: PropStation
var _figure: Node3D
var _worn: Array[Node3D] = []
var _tablet: Label3D
var _voice: Voice
var _arrow: MeshInstance3D
var _wrong := 0


func _ready() -> void:
	_figure = pivot(Vector3(0, 0.1, 0))
	var wood := "#c99a68"
	part(RomeTiringShapes.joined([[RomeTiringShapes.rod(0.03, 0.9), Vector3(0, 0.45, 0), "#5a3418"], [RomeTiringShapes.turned([Vector2(0.12, 0.8), Vector2(0.15, 0.9), Vector2(0.125, 1.05), Vector2(0.165, 1.25), Vector2(0.16, 1.36), Vector2(0.05, 1.43), Vector2(0.042, 1.5), Vector2(0, 1.5)], 20), RomeTiringShapes.at(0, 0, 0, Vector3.ZERO, Vector3(1.05, 1, 0.66)), wood],
		[RomeTiringShapes.ball(0.17, 0.24, 0.19, 20), Vector3(0, 1.6, 0.005), wood], [RomeTiringShapes.bar([Vector3(-0.18, 1.35, 0), Vector3(-0.27, 1.1, 0.02), Vector3(-0.3, 1.0, 0.14), Vector3(-0.3, 0.98, 0.26)], 0.028, 8), Vector3.ZERO, wood], [RomeTiringShapes.ball(0.075, 0.075, 0.1, 10), Vector3(-0.3, 0.98, 0.3), wood],
		[RomeTiringShapes.bar([Vector3(0.18, 1.35, 0), Vector3(0.26, 1.1, 0.0), Vector3(0.25, 0.86, 0.06)], 0.028, 8), Vector3.ZERO, wood], [RomeTiringShapes.ball(0.07, 0.1, 0.075, 10), Vector3(0.25, 0.82, 0.065), wood]]), Vector3.ZERO, _figure)
	_worn = [pivot(Vector3(0, 1.72, 0), _figure), pivot(Vector3(0, 1.47, 0), _figure), pivot(Vector3(-0.3, 0.98, 0.32), _figure)]
	_tablet = words("", 0.055, Vector3(0, 0.055, 0.352), Color("2a201a"), "serif_bold")
	_arrow = part(RomeTiringShapes.joined([[RomeTiringShapes.cut([Vector2(0, 0), Vector2(-0.07, 0.035), Vector2(-0.07, -0.035)], 0.01), Vector3.ZERO, "#dba93a"]]), Vector3.ZERO)
	_arrow.visible = false
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.1))
	_station = station("Dress the wooden actor", HINT, Vector3(0.6, 1.75, 0.5), Vector3(0, 0.95, 0), Vector3(0.35, 1.5, 2.2), Vector3(0, 0.98, 0))
	_station.field_of_view = 52.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		_arrow.visible = true
		_say_slot())
	_station.finished.connect(func() -> void: _arrow.visible = false)
	remember()
	dress()


func capture() -> Dictionary:
	return {"chosen": chosen, "known": known}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("chosen", [0, 0, 0])
	for i: int in 3:
		chosen[i] = clampi(int(was[i]), 0, _choices(i).size() - 1)
	known = (state.get("known", {}) as Dictionary).duplicate()
	dress()


static func _choices(which: int) -> Array[String]:
	return [HEADS, BODIES, HANDS][which] as Array[String]


## Who it is now: an entry of PARTS, or empty.
func who() -> Array:
	for role: Array in PARTS:
		if role[0] == HEADS[chosen[0]] and role[1] == BODIES[chosen[1]] and role[2] == HANDS[chosen[2]]:
			return role
	return []


func dress() -> void:
	for place: Node3D in _worn:
		for old: Node in place.get_children():
			place.remove_child(old)
			old.queue_free()
	if chosen[0] > 0:
		part(RomeTiringClothes.hat(HEADS[chosen[0]]), Vector3.ZERO, _worn[0])
	if chosen[1] > 0:
		part(RomeTiringClothes.garment(BODIES[chosen[1]], 0.72), Vector3.ZERO, _worn[1])
	if chosen[2] > 0:
		var what := HANDS[chosen[2]]
		var thing := part(RomeTiringGoods.item(what), Vector3.ZERO, _worn[2])
		match what:
			"staff":
				thing.position = Vector3(0, -1.06, 0.0)
			"lute":
				thing.position = Vector3(-0.16, 0.0, 0.06)
				thing.rotation = Vector3(0, 0, -0.9)
			"dagger", "knife":
				thing.rotation.x = -0.5
			"verses":
				thing.rotation.x = 0.9
			"book":
				thing.position = Vector3(0.04, 0.02, 0.04)
				thing.rotation.x = 0.35
	Blocks.light_from_probes(_figure)
	var role := who()
	_tablet.text = String(role[3]) if not role.is_empty() else "?"
	_arrow.position = [Vector3(-0.27, 1.75, 0.1), Vector3(-0.46, 1.35, 0.1), Vector3(-0.52, 1.08, 0.3)][slot] as Vector3


func _press(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		slot = posmod(slot + (1 if event.is_action_pressed(&"back") else -1), 3)
		sound(S + "tick", Vector3(0, 1.2, 0), -14.0)
		dress()
		_say_slot()
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		chosen[slot] = posmod(chosen[slot] + (1 if event.is_action_pressed(&"right") else -1), _choices(slot).size())
		sound(S + ("cloth" if slot < 2 else "tick"), Vector3(0, 1.2, 0), -10.0, randf_range(0.95, 1.15))
		dress()
		_say_slot()
	elif event.is_action_pressed(&"fire"):
		send_on()


func _say_slot() -> void:
	var id := _choices(slot)[chosen[slot]]
	var called := HAND_NAMES.get(id, "") as String
	if slot == 0:
		called = "nothing" if id.is_empty() else String(RomeTiringClothes.HATS[id][1])
	elif slot == 1:
		called = "nothing" if id.is_empty() else String(RomeTiringClothes.GARMENTS[id][3])
	Captions.say(self, "%s:  %s" % [SLOTS[slot], called], 4.0)


func send_on() -> void:
	var role := who()
	var tween := create_tween()
	if role.is_empty():
		tween.tween_property(_figure, "rotation:y", 0.35, 0.12)
		tween.tween_property(_figure, "rotation:y", -0.25, 0.16)
		tween.tween_property(_figure, "rotation:y", 0.0, 0.2)
		sound(S + "wood_1", Vector3(0, 1.0, 0), -6.0)
		Captions.say(self, WRONG[_wrong % WRONG.size()])
		_wrong += 1
		return
	tween.tween_property(_figure, "rotation:x", 0.22, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_figure, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound(S + "wood_0", Vector3(0, 0.2, 0), -8.0)
	known[role[3]] = true
	_voice.speak(role[4])
	if known.size() == PARTS.size():
		get_tree().create_timer(4.5, false).timeout.connect(func() -> void: Captions.say(self, "That is the whole company, and it has only the one actor."))
