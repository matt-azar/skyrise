class_name HospitalNightPaging
extends Prop
## The paging microphone and its cards. Choose one, hold the switch, and it is heard
## over whichever loudspeaker is nearest, in every room.

const DATA := "res://data/hospital/night_pages.json"
const BUSY := 5.0

var chosen := 0
var called := 0

var _pages: Array = []
var _station: PropStation
var _card: Node3D
var _card_words: Label3D
var _count: Label3D
var _needle: Node3D
var _light: MeshInstance3D
var _switch: Node3D
var _busy := 0.0


func _ready() -> void:
	remember()
	_pages = Building.read_json(DATA).pages
	_card = pivot(Vector3(-0.17, 0.915, 0.08))
	_card.rotation = Vector3(-0.32, 0.18, 0)
	rounded(Vector3(0.21, 0.13, 0.003), 0.001, Vector3(0, 0, 0.004), "#efe6cc r0.85", _card)
	box(Vector3(0.21, 0.014, 0.0034), Vector3(0, 0.05, 0.0042), "#17307f r0.4", _card)
	_card_words = HospitalNight.small_words(self, "", 0.021, Vector3(0, -0.012, 0.0072), HospitalNight.INK, "typed", _card)
	_card_words.width = 580
	_card_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_count = HospitalNight.small_words(self, "", 0.01, Vector3(0.09, 0.05, 0.0072), Color("ece4cf"), "sign", _card)
	_needle = pivot(Vector3(-0.17, 1.13, -0.017))
	box(Vector3(0.0018, 0.042, 0.001), Vector3(0, 0.02, 0), "#a02018 r0.5", _needle)
	_needle.rotation.z = 0.8
	_light = ball(0.012, Vector3(0.0, 1.17, -0.02), "#ff5030 g3")
	_light.visible = false
	_switch = pivot(Vector3(0.2, 0.79, 0.12))
	rounded(Vector3(0.05, 0.012, 0.026), 0.004, Vector3.ZERO, "#8a2018 r0.35", _switch)
	_station = station("Use the microphone", "[A] [D]  Choose a card      [E]  Read it to the whole floor      [Q]  Step away",
			Vector3(0.8, 0.5, 0.42), Vector3(0, 1.0, 0.02), Vector3(0.02, 1.2, 0.66), Vector3(0, 0.97, -0.02))
	_station.pressed.connect(_on_pressed)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"chosen": chosen, "called": called}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	chosen = clampi(int(saved.get("chosen", 0)), 0, _pages.size() - 1)
	called = int(saved.get("called", 0))
	_show()


func choose(which: int) -> void:
	chosen = posmod(which, _pages.size())
	_show()
	sound("page", _card.position, -12.0, 1.25)
	_card.rotation.x = -0.9
	create_tween().tween_property(_card, "rotation:x", -0.32, 0.18).set_trans(Tween.TRANS_BACK)


## Reads out the card. False while the last one is still being heard.
func call_out() -> bool:
	if _busy > 0.0:
		return false
	called += 1
	_busy = BUSY
	_light.visible = true
	sound("hospital_night_key", _switch.position, -8.0)
	create_tween().tween_property(_switch, "position:y", 0.784, 0.06)
	set_process(true)
	var line := "hospital_night/page_" + String(_pages[chosen][0])
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.page(line)
		if called == 1:
			hospital.remark("Has a clear voice, and used it.")
	fact("hospital_night_page")
	return true


func _process(delta: float) -> void:
	_busy -= delta
	_needle.rotation.z = lerpf(_needle.rotation.z, randf_range(-0.7, 0.35), 1.0 - exp(-14.0 * delta))
	if _busy <= 0.0:
		_light.visible = false
		_needle.rotation.z = 0.8
		_switch.position.y = 0.79
		set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		choose(chosen - 1)
	elif event.is_action_pressed(&"right"):
		choose(chosen + 1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		call_out()
	elif event.is_action_pressed(&"extra"):
		_station.leave()


func _show() -> void:
	_card_words.text = _pages[chosen][1]
	_count.text = "%d / %d" % [chosen + 1, _pages.size()]
