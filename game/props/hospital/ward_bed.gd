class_name HospitalWardBed
extends Prop
## An iron bed on the ward. The frame and the lower mattress come from data. This
## makes the backrest and its crank, the blanket, the chart, the round's card, the
## headphones and the call button. The origin is under the middle of the bed and the
## head is toward -Z.

const TOP := 0.6 # Of the mattress.
const HINGE := Vector3(0, TOP, -0.15)
const STEPS: Array[float] = [0.0, 20.0, 40.0, 58.0]
const CHART_AT := Vector3(-0.23, 0.66, 1.045)
const CARD_AT := Vector3(0.2, 0.6, 1.03)
const BUTTON_AT := Vector3(0.4, 0.74, -0.9)
const PHONES_AT := Vector3(-0.3, 1.0, -0.955)

@export var bed := 1

var who := "" ## The patient's id.
var is_made := false
var raised := 0 ## A step of the backrest.

var _ward: HospitalWard
var _facts: Dictionary = {}
var _back: Node3D
var _crank: Node3D
var _lower: MeshInstance3D
var _upper: MeshInstance3D
var _pillow: MeshInstance3D
var _bottle: MeshInstance3D
var _card: Node3D
var _tick: Label3D
var _phones: MeshInstance3D
var _phones_handle: Interactable
var _blanket_handle: Interactable
var _pillow_handle: Interactable
var _crank_handle: Interactable
var _button_handle: Interactable
var _seat: Seat
var _pulse: HospitalWardPulse
var _holding := ""
var _tween: Tween


func _ready() -> void:
	remember()
	who = Hospital.in_bed(bed)
	_facts = HospitalWard.about(who)
	is_made = bed == 9
	_back = pivot(HINGE)
	part(HotelParts.shared("hospital_ward_back", func() -> Array: return [HotelParts.box(0.9, 0.13, 0.82, 0, -0.13, -0.41, HospitalWardCloth.LINEN, 0.035)]), Vector3.ZERO, _back)
	_pillow = part(HospitalWardCloth.pillow(true), Vector3(0, 0.055, -0.6), _back)
	_lower = part(HospitalWardCloth.blanket(HospitalWardCloth.LEFT), Vector3(0, TOP, 0))
	_upper = part(HospitalWardCloth.blanket(HospitalWardCloth.TOP), -HINGE + Vector3(0, TOP, 0), _back)
	_bottle = part(bottle_mesh(), Vector3(-0.12, TOP + 0.06, 0.66))
	_bottle.rotation = Vector3(0, 0.5, 0)
	_bottle.hide()
	_make_crank()
	_make_foot()
	_make_button()
	_blanket_handle = handle("", Vector3(1.0, 0.16, 0.5), Vector3(0, TOP - 0.02, 0.68), _on_blanket)
	_pillow_handle = handle("", Vector3(0.6, 0.16, 0.34), Vector3(0, 0.08, -0.6), _on_pillow, _back)
	_phones = part(HotelParts.shared("hospital_ward_phones", _phones_parts), PHONES_AT)
	_phones_handle = handle("Listen to the hospital radio", Vector3(0.22, 0.26, 0.1), PHONES_AT + Vector3(0, -0.06, 0.02), func(_player: Player) -> void:
		if _ward != null:
			_ward.listen(0 if _ward.listening == bed else bed))
	_seat = Seat.new()
	_seat.name = "Pillow"
	_seat.prompt = "Lie down"
	_seat.size = Vector3(0.98, 0.8, 1.5)
	_seat.position = Vector3(0, 0.13, -0.68)
	add_child(_seat)
	_seat.used.connect(_on_lie_down)
	_pulse = HospitalWardPulse.new()
	_pulse.position = Vector3(0.27, TOP + 0.02, -0.08)
	add_child(_pulse)
	_pulse.set_up(_facts.get("pulse", {}) as Dictionary, String(Hospital.patient(who).get("name", "")))
	Blocks.light_from_probes(self)
	_dress(is_made)
	_tilt(0.0)
	_show_words()
	FloorManager.when_complete(_join)


func _join() -> void:
	_ward = HospitalWard.of(self)
	if _ward == null:
		return
	_ward.beds[bed] = self
	_ward.round_changed.connect(_show_card)
	_ward.round_began.connect(func() -> void:
		if bed == 7:
			_dress(true)
		_show_words())
	_ward.carrying.connect(func(id: String) -> void:
		_holding = id
		_show_words())
	_ward.radio_changed.connect(func() -> void:
		var mine := _ward.listening == bed
		_phones.visible = not mine
		_phones_handle.prompt = "Hang up the headphones" if mine else "Listen to the hospital radio")
	_ward.called.connect(func(which: int, on: bool) -> void:
		if which == bed:
			_button_handle.prompt = "Never mind the call button" if on else "Press the call button")
	_show_card()


func capture() -> Variant:
	return {"made": is_made, "raised": raised, "bottle": _bottle.visible}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	raised = clampi(int(saved.get("raised", 0)), 0, STEPS.size() - 1)
	_bottle.visible = bool(saved.get("bottle", false))
	_dress(bool(saved.get("made", is_made)))
	_tilt(STEPS[raised])
	_show_words()


func sleeper() -> Player:
	return _seat.sitter


## Lays the blanket at once.
func _dress(made: bool) -> void:
	is_made = made
	_lower.mesh = HospitalWardCloth.blanket(HospitalWardCloth.MADE if made else HospitalWardCloth.LEFT)
	_upper.visible = made
	_pillow.mesh = HospitalWardCloth.pillow(not made)
	_show_words()


## Makes or unmakes the bed. Bed 9 asks this when nobody can see it.
func dress(made: bool) -> void:
	_dress(made)


func _show_words() -> void:
	if _blanket_handle == null or _pillow_handle == null:
		return
	_blanket_handle.prompt = "Turn down the blanket" if is_made else "Straighten the blanket"
	if _holding == "ward_bottle":
		_blanket_handle.prompt = "Tuck in the hot-water bottle"
	elif _bottle.visible:
		_blanket_handle.prompt = "Take the hot-water bottle"
	_pillow_handle.prompt = "Take the temperature" if _holding == "ward_thermometer" else "Turn the pillow over"
	_crank_handle.prompt = "Crank the bed flat" if raised == STEPS.size() - 1 else "Crank the bed up"


func _on_blanket(player: Player) -> void:
	sound("hotel_sheets", Vector3(0, TOP, 0.4), -10.0, randf_range(0.95, 1.06))
	if _holding == "ward_bottle" and not _bottle.visible:
		var full := float(Hands.of(player).item.data.get("water", 0.0)) > 0.0
		Hands.of(player).discard()
		_bottle.show()
		Captions.say(self, String(_facts.get("bottle", "Tucked in at the foot. That is the best place for it.")) if full else "Cold and flat. It is the thought.")
		_show_words()
		return
	if _bottle.visible:
		_bottle.hide()
		Hands.of(player).take(make_bottle(true))
		_show_words()
		return
	_dress(not is_made)
	_lower.scale.y = 1.5
	_lower.position.y = TOP + 0.03
	var settle := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	settle.tween_property(_lower, ^"scale:y", 1.0, 0.7)
	settle.tween_property(_lower, ^"position:y", TOP, 0.7)
	if bed == 7 and not is_made and _ward != null:
		_ward.did(bed)
	elif is_made:
		Captions.say(self, "Smooth, with corners. The warmth stays under it.", 2.6)


func _on_pillow(_player: Player) -> void:
	if _holding == "ward_thermometer":
		sound("hotel_glass", Vector3(0, 0.8, -0.7), -26.0, 1.6)
		_pillow_handle.enabled = false
		await get_tree().create_timer(1.2, false).timeout
		_pillow_handle.enabled = true
		Captions.say(self, String(_facts.get("temperature", "98.6.")), 3.6)
		return
	if _tween != null and _tween.is_running():
		return
	sound("hotel_sheets", Vector3(0, 0.75, -0.7), -13.0, 1.25)
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_pillow, ^"position:y", 0.24, 0.25)
	_tween.parallel().tween_property(_pillow, ^"rotation:x", PI * 0.55, 0.28)
	_tween.tween_callback(func() -> void: _pillow.mesh = HospitalWardCloth.pillow(false))
	_tween.tween_property(_pillow, ^"rotation:x", TAU if _pillow.rotation.x < 0.1 else 0.0, 0.3)
	_tween.parallel().tween_property(_pillow, ^"position:y", 0.055, 0.3)
	_tween.tween_callback(func() -> void: _pillow.rotation.x = 0.0)
	if who == "dray" and _ward != null:
		_ward.did(bed)
	else:
		Captions.say(self, "Cool side up. The other side was still warm.", 2.6)


func _make_crank() -> void:
	_crank = pivot(Vector3(0, 0.36, 1.0))
	part(HotelParts.shared("hospital_ward_crank", func() -> Array:
		return [HotelParts.tube([Vector3(0, 0, 0), Vector3(0, 0, 0.07), Vector3(0.0, -0.02, 0.085), Vector3(0, -0.1, 0.085), Vector3(0, -0.12, 0.1), Vector3(0, -0.12, 0.17)] as Array[Vector3], 0.008, "#b9bcbc r0.28 m0.85"),
				HotelParts.turned(HotelParts.cylinder(0.028, 0.08, 0, -0.16, 0.14, "#1c1a19 r0.8"), Vector3(90, 0, 0))]), Vector3.ZERO, _crank)
	_crank_handle = handle("", Vector3(0.3, 0.26, 0.24), Vector3(0, 0.34, 1.08), func(_player: Player) -> void:
		raise((raised + 1) % STEPS.size()))


## Cranks the backrest to one of its steps.
func raise(step: int) -> void:
	var from := STEPS[raised]
	raised = step
	sound("hospital_ward_crank", Vector3(0, 0.4, 1.0), -10.0, randf_range(0.96, 1.04))
	var turning := create_tween().set_parallel()
	turning.tween_method(_tilt, from, STEPS[raised], 1.2).set_trans(Tween.TRANS_SINE)
	turning.tween_property(_crank, ^"rotation:z", _crank.rotation.z + TAU * (3.0 if STEPS[raised] > from else -4.0), 1.2)
	_show_words()


func _tilt(degrees: float) -> void:
	var angle := deg_to_rad(degrees)
	_back.rotation.x = angle
	# The eyes stay above the pillow.
	var eye := HINGE + Vector3(0, 0.27, -0.55).rotated(Vector3.RIGHT, angle)
	_seat.position = eye - Seat.EYE


## The chart on the left, and on the right the card that says what the round is to do here.
func _make_foot() -> void:
	handle("Read the chart for bed %d" % bed if bed != 7 else "Read your chart", Vector3(0.26, 0.34, 0.08), CHART_AT, func(player: Player) -> void:
		var page := "chart_" + who
		if bed == 9 and _ward != null and _ward.ivy_sleeps():
			page = "chart_ivy_asleep"
		HotelParts.read(self, player, "hospital_ward/" + page, CHART_AT + Vector3(0, 0, 0.012)))
	words(str(bed), 0.085, Vector3(0, 0.79, 1.012), Color("ece9de"), "sign")
	_card = pivot(CARD_AT)
	part(HotelParts.shared("hospital_ward_card", func() -> Array: return [HotelParts.box(0.25, 0.17, 0.003, 0, -0.085, 0, "#f3edd8 r0.9")]), Vector3.ZERO, _card)
	var text := words(String(_facts.get("card", "")), 0.033, Vector3(0, 0.0, 0.003), Color("25356b"), "hand", _card)
	text.line_spacing = -20.0
	_tick = words("✓", 0.16, Vector3(0.06, 0.0, 0.005), Color("b0302a"), "", _card)
	_tick.modulate.a = 0.85
	_card.hide()


func _show_card() -> void:
	_card.visible = _ward.on
	_tick.visible = _ward.done.has(bed)


func _make_button() -> void:
	_button_handle = handle("Press the call button", Vector3(0.12, 0.2, 0.12), BUTTON_AT, func(_player: Player) -> void:
		if _ward != null:
			sound("office80_button", BUTTON_AT, -14.0, 0.9)
			_ward.call_light(bed, not _ward.calls.has(bed)))


func _phones_parts() -> Array:
	const BLACK := "#1c1a19 r0.8"
	var band: Array[Vector3] = []
	for i: int in 11:
		var turn := PI * i / 10.0
		band.append(Vector3(cos(turn) * 0.075, sin(turn) * 0.085 - 0.06, 0.02))
	return [HotelParts.tube(band, 0.005, "#b9bcbc r0.28 m0.85"),
			HotelParts.turned(HotelParts.cylinder(0.062, 0.028, -0.07, -0.09, 0.02, BLACK), Vector3(0, 0, 90)),
			HotelParts.turned(HotelParts.cylinder(0.062, 0.028, 0.07, -0.09, 0.02, BLACK), Vector3(0, 0, 90)),
			HotelParts.tube([Vector3(0.075, -0.1, 0.02), Vector3(0.08, -0.17, 0.02), Vector3(0.03, -0.24, 0.015), Vector3(-0.05, -0.2, 0.005), Vector3(-0.09, -0.1, -0.01), Vector3(-0.12, 0.0, -0.02)] as Array[Vector3], 0.003, BLACK)]


func _on_lie_down(player: Player) -> void:
	(func() -> void: player.pitch = 0.05 if raised > 0 else 0.3).call_deferred()
	sound("rome_caesar_sheets", Vector3(0, TOP, 0), -12.0, 0.95)
	Captions.say(self, String(_facts.get("lie", "Still warm.")), 3.4)
	if bed == 7:
		var rest := HospitalWardRest.new()
		rest.bed = self
		add_child(rest)


## True if the player has the headphones of this bed on.
func has_music() -> bool:
	return _ward != null and _ward.listening == bed


static func bottle_mesh() -> ArrayMesh:
	return HotelParts.shared("hospital_ward_bottle", func() -> Array:
		return [HotelParts.box(0.19, 0.05, 0.25, 0, -0.025, 0, "#1c3a94 r1", 0.024), HotelParts.box(0.09, 0.03, 0.07, 0, -0.015, -0.145, "#1c3a94 r1", 0.012),
				HotelParts.turned(HotelParts.cylinder(0.035, 0.03, 0, -0.015, -0.19, "#7a1c14 r0.6"), Vector3(90, 0, 0)),
				HotelParts.box(0.194, 0.02, 0.03, 0, -0.01, -0.04, "#ddd3ba r1", 0.008), HotelParts.box(0.194, 0.02, 0.03, 0, -0.01, 0.05, "#ddd3ba r1", 0.008)])


static func make_bottle(full: bool) -> Held:
	var held := Held.new(&"ward_bottle", "Hot-water bottle", Vector3(0.2, 0.06, 0.32))
	var mesh := MeshInstance3D.new()
	mesh.mesh = bottle_mesh()
	mesh.position.y = 0.03
	held.add_child(mesh)
	held.data = {"water": 1.0 if full else 0.0}
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.25, 0)), Vector3(0.2, -0.27, -0.5))
	return held
