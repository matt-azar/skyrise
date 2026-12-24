extends HospitalXrayProp
## Ten boxes nobody has opened, and ten films of what is in them. The visitor puts each
## film by the box it belongs to, shakes a few, and pulls the lever to see.

const THINGS := ["watch", "bulb", "keys", "glasses", "scissors", "harmonica", "shell", "corkscrew", "top", "padlock"]
const ORDER := [6, 3, 9, 0, 7, 1, 8, 4, 2, 5] # Which box has which, at first.
const LEVER := 10

var picks: Array = ["", "", "", "", "", "", "", "", "", ""] # The film by each box.
var order: Array = ORDER.duplicate()
var is_open := false
var chosen := 0

var _station: PropStation
var _sheets: Array[MeshInstance3D] = []
var _fronts: Array[Node3D] = []
var _insides: Array[Node3D] = []
var _cards: Array[Label3D] = []
var _lamps: Array[StandardMaterial3D] = []
var _frame: MeshInstance3D
var _lever: Node3D
var _eye := Vector3.ZERO
var _busy := false


func _ready() -> void:
	for i: int in 10:
		_build_cell(i)
	_lever = pivot(Vector3(1.29, 1.42, 0.0))
	rounded(Vector3(0.05, 0.30, 0.10), 0.01, Vector3(0, 0, 0), "#b58a3e r0.32 m0.85", self).position = Vector3(1.275, 1.42, 0.0)
	cylinder(0.010, 0.26, Vector3(0.03, 0.13, 0.05), CHROME, _lever)
	ball(0.028, Vector3(0.03, 0.27, 0.05), "#c02a1a r0.25", _lever)
	_frame = part(Shapes.tube(PackedVector3Array([Vector3(-0.232, -0.235, 0), Vector3(0.232, -0.235, 0), Vector3(0.232, 0.235, 0), Vector3(-0.232, 0.235, 0), Vector3(-0.232, -0.235, 0)]), 0.005, Blocks.material("#4a7cff r0.3 g1.6")), Vector3.ZERO)
	_frame.visible = false
	_station = station("Guess what is in the boxes", "", Vector3(2.4, 1.0, 0.14), Vector3(0, 1.42, 0.10), Vector3(0, 1.5, 1.35), Vector3(0, 1.42, 0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_key)
	_station.began.connect(func() -> void:
		set_process(true)
		_eye = Vector3.ZERO
		_choose(chosen))
	_station.finished.connect(func() -> void:
		set_process(false)
		_frame.visible = false)
	set_process(false)
	remember()
	_draw_all()


static func _at(i: int) -> Vector3:
	if i == LEVER:
		return Vector3(1.26, 1.42, 0.05)
	return Vector3((i % 5 - 2) * 0.48, 1.665 if i < 5 else 1.165, 0.035)


func _build_cell(i: int) -> void:
	var at := _at(i)
	# A small lit window for a film, on the left
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("dfe6f0")
	glass.emission_enabled = true
	glass.emission = Color("dfeaff")
	glass.emission_energy_multiplier = 0.85
	rounded(Vector3(0.208, 0.255, 0.012), 0.004, at + Vector3(-0.118, 0.075, 0.0), CHROME)
	var pane := part(BoxMesh.new(), at + Vector3(-0.118, 0.075, 0.002))
	(pane.mesh as BoxMesh).size = Vector3(0.192, 0.239, 0.012)
	pane.material_override = glass
	_sheets.append(null)
	# The box, on the right, in its own pigeonhole
	box(Vector3(0.215, 0.255, 0.004), at + Vector3(0.112, 0.075, -0.004), "#3a2a20 r0.9")
	var inside := pivot(at + Vector3(0.112, -0.03, 0.045))
	inside.visible = false
	_insides.append(inside)
	var paints := ["#a88454 r0.85", "#8f6a42 r0.85", "#b89868 r0.85"]
	var front := pivot(at + Vector3(0.112, 0.2, 0.004))
	var card := rounded(Vector3(0.205, 0.245, 0.09), 0.004, Vector3(0, -0.125, 0.045), paints[i % 3], front)
	card.name = "Box"
	box(Vector3(0.207, 0.006, 0.092), Vector3(0, -0.055, 0.045), "#6a4a2c r0.8", front)
	box(Vector3(0.022, 0.247, 0.092), Vector3(0.0, -0.125, 0.0455), "#d8c49a r0.7", front) # Tape
	words("?", 0.075, Vector3(0.0, -0.15, 0.093), Color("4a3018"), "serif_bold", front)
	words("ABCDEFGHIJ"[i], 0.024, Vector3(-0.075, -0.028, 0.0915), Color("4a3018"), "typed", front)
	_fronts.append(front)
	# The card under both, and a cobalt lamp for a right guess
	box(Vector3(0.40, 0.082, 0.003), at + Vector3(-0.022, -0.115, 0.002), "#ece4cc r0.9")
	var label := words("", 0.0235, at + Vector3(-0.022, -0.115, 0.0045), Color("2a2420"), "typed")
	label.width = 0.385 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -14.0
	_cards.append(label)
	var lamp_paint := StandardMaterial3D.new()
	lamp_paint.albedo_color = Color("16245a")
	lamp_paint.emission_enabled = true
	lamp_paint.emission = Color("3a6bff")
	lamp_paint.emission_energy_multiplier = 0.0
	ball(0.012, at + Vector3(0.205, -0.115, 0.008), BLUE).material_override = lamp_paint
	_lamps.append(lamp_paint)


func _inside(i: int) -> String:
	return THINGS[int(order[i])]


func _draw_all() -> void:
	for i: int in 10:
		_draw_film(i)
		_cards[i].text = String(HospitalXrayFilm.info(_inside(i)).box)
		for old: Node in _insides[i].get_children():
			old.queue_free()
		var shown := HospitalXrayThings.model(_inside(i))
		var size := HospitalXrayThings.size_of(_inside(i))
		var fit := minf(0.145 / size.x, 0.19 / size.y)
		shown.scale = Vector3.ONE * minf(fit, 2.4)
		_insides[i].add_child(shown)
		_insides[i].visible = is_open
		_fronts[i].rotation.x = -2.0 if is_open else 0.0
		_fronts[i].visible = not is_open
		_lamps[i].emission_energy_multiplier = 3.0 if is_open and picks[i] == _inside(i) else 0.0
	_lever.rotation.x = 1.3 if is_open else 0.0


func _draw_film(i: int) -> void:
	if _sheets[i] != null:
		_sheets[i].queue_free()
		_sheets[i] = null
	if picks[i] == "":
		return
	var sheet := HospitalXrayFilm.sheet(String(picks[i]), 0.180, {}, 0.95)
	sheet.position = _at(i) + Vector3(-0.118, 0.075, 0.0095)
	add_child(sheet)
	_sheets[i] = sheet


func _choose(now: int) -> void:
	chosen = now
	_frame.visible = now != LEVER
	_frame.position = _at(now) + Vector3(0, 0.0, 0.02)
	if now != LEVER and not is_open:
		Captions.say(self, "It says: " + _cards[now].text, 3.0)
	_hint()


func _hint() -> void:
	if is_open:
		_station.say_hint("[A] [D]  Look along     [E]  Close the boxes and mix them up")
	elif chosen == LEVER:
		_station.say_hint("[E]  Pull the lever and see")
	else:
		_station.say_hint("[A] [D]  Choose a box     [W] [S]  Try a film by it     [E]  Shake it     The lever is at the end")


func _key(event: InputEvent) -> void:
	if _busy:
		return
	var move := way(event)
	if move.x != 0:
		sound("hospital_xray_tock", _at(chosen), -14.0)
		_choose(posmod(chosen + move.x, 11))
	elif move.y != 0 and not is_open and chosen != LEVER:
		try_film(chosen, move.y)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		if is_open:
			_close()
		elif chosen == LEVER:
			pull()
		else:
			_shake(chosen)


## Puts the next film that isn't by another box here.
func try_film(i: int, by: int) -> void:
	var free: Array = [""]
	for id: String in THINGS:
		if id == picks[i] or id not in picks:
			free.append(id)
	picks[i] = free[posmod(free.find(picks[i]) + by, free.size())]
	sound("hospital_xray_film", _at(i), -8.0, 1.1)
	_draw_film(i)


func _shake(i: int) -> void:
	var tween := create_tween()
	for angle: float in [0.05, -0.05, 0.04, -0.03, 0.0]:
		tween.tween_property(_fronts[i], "rotation:z", angle, 0.06)
	HospitalXrayThings.shake(self, _inside(i), _at(i))


func pull() -> void:
	if _busy or is_open:
		return
	_busy = true
	_frame.visible = false
	sound("hospital_xray_clunk", _at(LEVER), -3.0)
	create_tween().tween_property(_lever, "rotation:x", 1.3, 0.25).set_trans(Tween.TRANS_BACK)
	await get_tree().create_timer(0.5, false).timeout
	var good := 0
	for i: int in 10:
		_insides[i].visible = true
		create_tween().tween_property(_fronts[i], "rotation:x", -2.0, 0.3).set_trans(Tween.TRANS_BACK)
		var is_right: bool = picks[i] == _inside(i)
		if is_right:
			good += 1
			_lamps[i].emission_energy_multiplier = 3.0
			Sounds.play(self, "hospital_xray_right", _at(i), -9.0, 0.9 + good * 0.035)
		else:
			sound("hospital_xray_drop", _at(i), -9.0)
		await get_tree().create_timer(0.38, false).timeout
		_fronts[i].visible = false
	is_open = true
	_busy = false
	var hospital := Hospital.of(self)
	var how := "Nobody has ever got all ten before. Walter Pike got nine, and he packed them." if good == 10 else ("%d of ten. Walter Pike got nine, and he packed them." % good if good > 0 else "None at all, which is harder than it sounds.")
	Captions.say(self, how, 5.0)
	if hospital != null:
		hospital.remark("Saw into ten boxes. Right about %s." % ("all ten" if good == 10 else str(good)))
	Facts.put("hospital_boxes", good)
	if _station.player != null:
		_hint()


func _close() -> void:
	is_open = false
	order.shuffle()
	picks = ["", "", "", "", "", "", "", "", "", ""]
	sound("hospital_xray_cassette", _at(2), -4.0, 0.8)
	_draw_all()
	_choose(0)


## Leans toward the box in question.
func _process(delta: float) -> void:
	var at := _at(chosen)
	var goal := Vector3(at.x * 0.8, 1.44 + (at.y - 1.42) * 0.7, 0.0)
	_eye = goal if _eye == Vector3.ZERO else _eye.lerp(goal, 1.0 - exp(-6.0 * delta))
	var eye := to_global(_eye + Vector3(0, 0.04, 1.02))
	_station.aim(Transform3D(Basis.looking_at(to_global(_eye) - eye), eye))


func capture() -> Dictionary:
	return {"picks": picks, "order": order, "open": is_open}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("picks", picks)
	if saved.size() == 10:
		picks = saved.duplicate()
	saved = state.get("order", order)
	if saved.size() == 10:
		order = saved.duplicate()
	is_open = bool(state.get("open", false))
	_draw_all()
