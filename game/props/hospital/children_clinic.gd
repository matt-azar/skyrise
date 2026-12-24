class_name HospitalChildrenClinic
extends HospitalChildrenProp
## The toys' treatment table. Eight patients wait on the bench behind it and come one
## after another. Each has its own treatment (children_care_*.gd), and then goes to a
## bed (children_beds.gd). The origin is on the ground, and whoever works stands at +Z.

const TOP := 0.845 # Of the padded cloth.
const BENCH := Vector3(-0.985, 0.875, -0.5) # Its left end, and the height of the seat.
const ABOVE := Vector3(0.05, 1.375, -0.55) # Otto's shelf.
const CARES: Dictionary[String, String] = {"bear": "button", "soldier": "temperature", "rabbit": "sew", "elephant": "squeak",
	"duck": "wind", "giraffe": "plaster", "owl": "glue", "dog": "coat"}
const GROUP := &"hospital_children_clinic"
const LINES := "hospital_children/"

## Who has been treated, in the order they were seen.
var mended: Array = []
var signature: Array = []
## Whether the whole ward was ever finished.
var is_doctor := false
## Who is on the table, or "".
var current := ""
var care: HospitalChildrenCare

var _station: PropStation
var _voice: Voice
var _name: Label3D
var _complaint: Label3D
var _waiting: Dictionary[String, HospitalChildrenToy] = {}
var _patient: HospitalChildrenToy
var _diploma: Document
var _is_moving := false


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_station = station("See the next patient", "", Vector3(1.5, 0.5, 0.5), Vector3(0, 1.0, 0.08), Vector3(0, TOP + 0.7, 0.9), Vector3(0, TOP + 0.145, 0))
	_station.wants_mouse = true
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void:
		set_process(false)
		if care != null:
			care.press(false, true))
	_voice = Voice.add_to(self, Vector3(-0.8, TOP + 0.12, -0.12))
	_name = words("", 0.026, Vector3(0.8, TOP + 0.175, -0.128), INK, "typed")
	_complaint = words("", 0.016, Vector3(0.8, TOP + 0.105, -0.13), INK, "hand")
	for label: Label3D in [_name, _complaint]:
		label.rotation.x = -0.2
		label.visibility_range_end = 6.0
	_diploma = Document.new()
	_diploma.name = "Diploma"
	_diploma.text = "hospital_children/diploma"
	_diploma.lying = false
	_diploma.position = Vector3(-0.52, TOP + 0.105, -0.27)
	_diploma.rotation.x = -0.12
	add_child(_diploma)
	set_process(false)
	_show_bench()
	FloorManager.when_complete(_show_beds)


func capture() -> Variant:
	return {"mended": mended, "signature": signature, "doctor": is_doctor}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	mended = []
	for id: String in saved.get("mended", []):
		if id in HospitalChildrenToy.ORDER and id not in mended:
			mended.append(id)
	signature = (saved.get("signature", []) as Array).duplicate(true)
	is_doctor = bool(saved.get("doctor", false))
	_clear_table()
	_show_bench()
	_show_beds()


## The next to be seen, or "" when all are in bed.
func next_patient() -> String:
	for id: String in HospitalChildrenToy.ORDER:
		if id not in mended:
			return id
	return ""


## Brings the next patient from the bench to the table.
func call_next() -> void:
	if not current.is_empty() or _is_moving:
		return
	var id := next_patient()
	if id.is_empty():
		_start_round_again()
		return
	current = id
	_is_moving = true
	_patient = _waiting[id]
	_waiting.erase(id)
	var about := HospitalChildrenToy.about(id)
	_name.text = String(about.name).to_upper()
	_complaint.text = about.complaint
	_voice.speak(LINES + "call_" + id)
	sound(P + "hop", _patient.position, -6.0)
	await _hop(_patient, Transform3D(Basis.IDENTITY, Vector3(0, TOP, 0)), 0.25, 0.7)
	_is_moving = false
	_begin_care()
	renew_hint()


func renew_hint() -> void:
	if current.is_empty():
		_station.say_hint("Click or [E]  %s      [Esc]  Leave" % ("See the next patient" if not next_patient().is_empty() else "Everybody up. Start the round again"))
	else:
		_station.say_hint((care.hint() if care != null else "") + "      [Esc]  Leave")


func _begin_care() -> void:
	care = (load("res://game/props/hospital/children_care_%s.gd" % CARES[current]) as GDScript).new() as HospitalChildrenCare
	care.toy = _patient
	care.table = self
	care.position = Vector3(0, TOP, 0)
	add_child(care)
	remove_child(_patient)
	care.add_child(_patient)
	_patient.transform = Transform3D.IDENTITY
	care.finished.connect(_on_mended)
	care.begin()


func _on_mended() -> void:
	var id := current
	_is_moving = true
	if id == "giraffe":
		signature = _patient.signature.duplicate(true)
	mended.append(id)
	sound(P + "done", Vector3(0, TOP + 0.2, 0), -5.0)
	_station.say_hint("[Esc]  Leave")
	fact("hospital_children_" + id)
	await get_tree().create_timer(2.6, false).timeout
	if current != id: # The floor was left, or a save came in.
		return
	_patient.show_as(true)
	if id == "giraffe":
		_patient.signature = signature
		_patient.cast.restore_strokes(signature)
	_patient.reparent(self)
	care.queue_free()
	care = null
	sound(P + "hop", _patient.position, -6.0, 0.9)
	await _hop(_patient, Transform3D(Basis(Vector3.UP, PI), Vector3(0.95, 1.0, 1.35)), 0.4, 0.8)
	if current != id:
		return
	var beds := _beds()
	if beds != null:
		beds.tuck_in(_patient)
	else:
		_patient.queue_free()
	_patient = null
	current = ""
	_name.text = ""
	_complaint.text = ""
	_is_moving = false
	if next_patient().is_empty():
		_finish_round()
	renew_hint()


func _finish_round() -> void:
	is_doctor = true
	_diploma.show()
	_diploma.enabled = true
	_voice.speak(LINES + "all_done")
	fact("hospital_children_all")
	var there := hospital()
	if there != null:
		there.remark("Mended eight toys. All of them made it.")


func _start_round_again() -> void:
	mended.clear()
	signature.clear()
	_voice.speak(LINES + "again")
	sound(P + "hop", BENCH, -4.0, 0.8)
	_show_beds()
	_show_bench()
	renew_hint()


func _show_bench() -> void:
	for old: HospitalChildrenToy in _waiting.values():
		old.queue_free()
	_waiting.clear()
	var x := BENCH.x
	for id: String in HospitalChildrenToy.ORDER:
		var half := HospitalChildrenToy.SIZES[id].x
		if id == "dog":
			if id not in mended:
				var otto := HospitalChildrenToy.make(id, self)
				otto.position = ABOVE
				_waiting[id] = otto
			continue
		x += half + 0.014
		if id not in mended:
			var toy := HospitalChildrenToy.make(id, self)
			toy.position = Vector3(x, BENCH.y, BENCH.z)
			toy.rotation.y = 0.14 * sin(x * 9.0) - x * 0.12
			_waiting[id] = toy
		x += half + 0.014
	_diploma.visible = is_doctor
	_diploma.enabled = is_doctor


func _show_beds() -> void:
	var beds := _beds()
	if beds != null:
		beds.show_patients(mended, signature)


func _beds() -> HospitalChildrenBeds:
	return get_tree().get_first_node_in_group(HospitalChildrenBeds.GROUP) as HospitalChildrenBeds if is_inside_tree() else null


func _clear_table() -> void:
	current = ""
	_is_moving = false
	_name.text = ""
	_complaint.text = ""
	if care != null:
		care.queue_free()
		care = null
	elif _patient != null:
		_patient.queue_free()
	_patient = null


func _hop(toy: Node3D, to: Transform3D, high: float, seconds: float) -> void:
	var from := toy.transform
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		toy.transform = from.interpolate_with(to, smoothstep(0.0, 1.0, t))
		toy.position.y += sin(t * PI) * high, 0.0, 1.0, seconds)
	await tween.finished


func _on_began() -> void:
	set_process(true)
	if current.is_empty() and not next_patient().is_empty():
		call_next()
	renew_hint()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouse and care != null:
		var ray := pointer((event as InputEventMouse).position)
		care.point(ray[0] - care.position, ray[1])
	var by_hand := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if by_hand or event.is_action(&"fire") or event.is_action(&"interact"):
		if event.is_echo():
			return
		var down := event.is_pressed()
		if care != null and not care.is_done:
			care.press(down, by_hand)
		elif down and care == null:
			call_next()
	elif care != null and not care.is_done:
		if event.is_action_pressed(&"left"):
			care.step(-1)
		elif event.is_action_pressed(&"right"):
			care.step(1)


func _process(delta: float) -> void:
	if care != null and not care.is_done:
		care.slide(_station.stick(), delta)
		care.tick(delta)
