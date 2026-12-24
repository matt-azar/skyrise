class_name HospitalNightTray
extends Prop
## A cart by the ward door where a patient's supper is laid by their diet card. Ring,
## and look at something else: the tray goes up while nobody watches, and comes back
## with a note. A tray laid wrong is thanked for too.

const MOST := 4
const SPOTS: Array[Vector3] = [Vector3(-0.13, 0, 0.055), Vector3(0.04, 0, -0.055), Vector3(0.15, 0, 0.07), Vector3(-0.02, 0, 0.08)]
## What each card asks for. An empty list takes anything; "twice" wants pairs.
const DIETS: Dictionary[String, Array] = {
	"quill": ["toast"], "renner": ["broth"], "tull": ["honey_lemon"], "moss": [], "dray": ["rice_pudding"], "abbott": ["beef_tea", "spinach"],
	"visitor": [], "lindgren": ["twice"], "ivy": ["milk"], "crane": ["egg"],
}
const AWAY_SECONDS := 9.0

enum { HERE, WAITING, AWAY }

var bed := 1
var laid: Array[String] = []
var state := HERE
## Patients who have had what their card says.
var served: Array[String] = []

var _tray: Node3D
var _things: Node3D
var _card_name: Label3D
var _card_diet: Label3D
var _card: Node3D
var _put: Interactable
var _ring: Interactable
var _bell: Node3D
var _note: Document


func _ready() -> void:
	remember()
	_tray = pivot(Vector3(-0.1, 0.862, 0.02))
	rounded(Vector3(0.52, 0.012, 0.34), 0.005, Vector3(0, 0.006, 0), "#b9bcbc r0.28 m0.85", _tray)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.52, 0.022, 0.012), 0.005, Vector3(0, 0.014, side * 0.165), "#b9bcbc r0.28 m0.85", _tray)
		rounded(Vector3(0.012, 0.022, 0.34), 0.005, Vector3(side * 0.255, 0.014, 0), "#b9bcbc r0.28 m0.85", _tray)
	box(Vector3(0.44, 0.002, 0.28), Vector3(0, 0.0135, 0), "#e9e5d8 r0.95", _tray)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.44, 0.0022, 0.008), Vector3(0, 0.0138, side * 0.12), "#17307f r0.9", _tray)
	box(Vector3(0.05, 0.004, 0.14), Vector3(-0.21, 0.016, 0.02), "#e9e5d8 r0.95", _tray)
	_things = pivot(Vector3(0, 0.0145, 0), _tray)
	_card = pivot(Vector3(0, 1.31, -0.17))
	_card.rotation.x = -0.1
	rounded(Vector3(0.4, 0.23, 0.004), 0.001, Vector3(0, 0, 0), "#efe6cc r0.85", _card)
	box(Vector3(0.4, 0.05, 0.0044), Vector3(0, 0.088, 0.0002), "#17307f r0.4", _card)
	_card_name = HospitalNight.small_words(self, "", 0.026, Vector3(0, 0.089, 0.004), Color("ece4cf"), "sign", _card)
	_card_diet = HospitalNight.small_words(self, "", 0.05, Vector3(0, -0.02, 0.004), Color("25356b"), "hand", _card)
	_card_diet.width = 440
	_card_diet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_diet.line_spacing = -16.0
	handle("Turn to the next card", Vector3(0.44, 0.28, 0.06), _card.position, func(_player: Player) -> void: turn_to(bed % 10 + 1))
	_put = handle("", Vector3(0.52, 0.16, 0.34), _tray.position + Vector3(0, 0.08, 0), _on_tray)
	_bell = pivot(Vector3(0.32, 0.862, 0.06))
	lathe([Vector2(0.045, 0), Vector2(0.047, 0.012), Vector2(0.04, 0.034), Vector2(0.02, 0.047), Vector2(0, 0.05)], Vector3.ZERO, "#b58a3e r0.25 m0.9", _bell)
	cylinder(0.006, 0.018, Vector3(0, 0.057, 0), "chrome", _bell)
	_ring = handle("Ring for the ward", Vector3(0.14, 0.14, 0.16), _bell.position + Vector3(0, 0.05, 0), func(_player: Player) -> void: send())
	_refresh()


func capture() -> Variant:
	return {"bed": bed, "laid": laid, "served": served}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	bed = clampi(int(from.get("bed", 1)), 1, 10)
	laid.clear()
	for id: String in from.get("laid", []):
		if HospitalNightFood.ALL.has(id):
			laid.append(id)
	served.clear()
	for who: String in from.get("served", []):
		served.append(who)
	_refresh()


func turn_to(number: int) -> void:
	bed = number
	_clear_note()
	sound("page", _card.position, -10.0, 1.2)
	_card.rotation.x = -0.8
	create_tween().tween_property(_card, "rotation:x", -0.1, 0.2).set_trans(Tween.TRANS_BACK)
	_refresh()


## Whether the tray holds what the card asks for, and nothing else.
func is_right() -> bool:
	var wants: Array = DIETS[Hospital.in_bed(bed)]
	if laid.is_empty():
		return false
	if wants.is_empty():
		return true
	if wants[0] == "twice":
		return laid.all(func(id: String) -> bool: return laid.count(id) == 2)
	return laid.size() == wants.size() and wants.all(func(id: String) -> bool: return id in laid)


func _on_tray(player: Player) -> void:
	if state == AWAY:
		return
	_clear_note()
	var food := HospitalNightFood.carried(self)
	if not food.is_empty() and food != "cup" and laid.size() < MOST:
		Hands.of(player).discard()
		laid.append(food)
		sound("clink", _tray.position, -10.0)
	elif not laid.is_empty() and Hands.carried(self) == null:
		Hands.of(player).take(HospitalNightFood.make(laid.pop_back()))
		sound("clink", _tray.position, -14.0, 1.1)
	elif laid.size() >= MOST:
		Captions.say(self, "It holds four. Mr. Lindgren has asked about a second tray.", 2.6)
	else:
		Captions.say(self, "What the card says goes here. The kitchen is just beside you.", 2.6)
	_refresh()


func send() -> void:
	sound("desk_bell", _bell.position, -8.0)
	if state != HERE:
		return
	if laid.is_empty():
		Captions.say(self, "(Somebody on the ward sits up, and lies down again.)", 2.4)
		return
	_clear_note()
	state = WAITING
	_refresh()
	Captions.say(self, "They'll come for it. They don't like to be watched.", 2.6)
	HospitalNight.unseen(self, _tray.position, _go_up)


func _go_up() -> void:
	if state != WAITING:
		return
	state = AWAY
	_tray.visible = false
	_refresh()
	sound("door_close", _tray.position, -20.0, 1.2)
	await get_tree().create_timer(AWAY_SECONDS, false).timeout
	if is_inside_tree():
		HospitalNight.unseen(self, _tray.position, _come_back)


func _come_back() -> void:
	if state != AWAY:
		return
	var who := Hospital.in_bed(bed)
	var was_right := is_right()
	state = HERE
	_tray.visible = true
	laid.clear()
	if was_right and who not in served:
		served.append(who)
	fact("hospital_night_tray")
	HospitalNight.tell(self, &"served", {"bed": bed})
	_note = Document.new()
	_note.text = "hospital_night/thanks_" + (who if was_right else "other")
	_note.name = "Thanks"
	_note.position = Vector3(0.02, 0.02, 0.0)
	_note.rotation.y = 0.12
	_tray.add_child(_note)
	_note.finished.connect(func() -> void: HospitalNight.allow(_put, true)) # Once it has been read.
	sound("clink", _tray.position, -14.0)
	var hospital := Hospital.of(self)
	if hospital != null and served.size() == 1:
		hospital.remark("Laid a tray by the card. The tray came back empty.")
	_refresh()


func _clear_note() -> void:
	if _note != null:
		_note.queue_free()
		_note = null


func _refresh() -> void:
	var who := Hospital.patient(Hospital.in_bed(bed))
	_card_name.text = "BED %d    %s" % [bed, String(who.get("name", "")).to_upper()]
	_card_diet.text = String(who.get("diet", ""))
	for old: Node in _things.get_children():
		_things.remove_child(old)
		old.queue_free()
	for i: int in laid.size():
		var thing := HospitalNightFood.make(laid[i])
		thing.position = SPOTS[i]
		_things.add_child(thing)
	HospitalNight.allow(_put, state != AWAY and _note == null)
	_put.prompt = "Lay the tray" if laid.is_empty() else "Add to the tray, or take something back"
