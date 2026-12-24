class_name HospitalFrontForm
extends Prop
## Being admitted. Six questions on a form, a paper wristband with a stamp on it,
## and a chart to carry. Whoever has been admitted can start again here.

const KEYS := "[1] - [4]  Answer      [Esc]  Leave it"
const DEPTH := 0.0095

## Question id to the number of the answer.
var answers: Dictionary = {}
var is_busy := false

var _station: PropStation
var _sheet: Node3D
var _paper: MeshInstance3D
var _pen: Node3D
var _band: Node3D
var _stamp: Node3D
var _asking := ""


func _ready() -> void:
	_sheet = pivot(Vector3(0, DEPTH, 0.012))
	_pen = pivot(Vector3(0.165, 0.008, 0.02))
	cylinder(0.0045, 0.14, Vector3(0, 0.07, 0), HospitalFront.COBALT, _pen)
	cylinder(0.0048, 0.018, Vector3(0, 0.022, 0), HospitalFront.STEEL, _pen)
	cylinder(0.002, 0.014, Vector3(0, 0.006, 0), HospitalFront.STEEL, _pen)
	_rest_pen()
	_stamp = pivot(Vector3(-0.21, 0.0, -0.05))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.075, 0.02, 0.045), 0.005, Vector3(0, 0.01, 0), HospitalFront.BLACK)
	made.lathe([Vector2(0, 0.02), Vector2(0.012, 0.02), Vector2(0.01, 0.035), Vector2(0.018, 0.06), Vector2(0.015, 0.078), Vector2(0, 0.084)], Vector3.ZERO, HospitalFront.BIRCH)
	HospitalFront.still(_stamp, made)
	_station = station("Fill in the form", KEYS, Vector3(0.3, 0.06, 0.38), Vector3(0, 0.04, 0), Vector3(0, 0.46, 0.2), Vector3(0, 0, 0.0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	_draw()
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital == null:
			return
		hospital.restored.connect(_recall)
		hospital.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"discharged":
				_draw())
		if hospital.is_restored:
			_recall())


func is_admitted() -> bool:
	return bool(HospitalFront.memory(self).get("front_admitted", false))


## Answers the question being asked, counting from 0.
func answer(pick: int) -> void:
	if is_busy or _asking.is_empty():
		return
	if _asking == "again":
		_again(pick)
		return
	var question := _question()
	if pick < 0 or pick >= (question.answers as Array).size():
		return
	is_busy = true
	Captions.offer(self, [])
	answers[question.id] = pick
	sound("pen_scratch", Vector3(0, 0.03, 0), -8.0, randf_range(0.95, 1.05))
	var line := (HospitalFront.data().form as Array).find(question)
	_pen.rotation = Vector3(0.5, 0, -0.5)
	_pen.position = Vector3(-0.07, DEPTH, -0.075 + line * 0.0415)
	var write := create_tween()
	write.tween_property(_pen, "position:x", 0.05, 0.7)
	_draw()
	Captions.say(self, HospitalFront.data().replies[question.id][pick])
	await write.finished
	await get_tree().create_timer(1.0, false).timeout
	is_busy = false
	if _station.in_use():
		_ask()


func _begin() -> void:
	if is_busy:
		return
	if is_admitted() or HospitalFront.memory(self).get("front_discharged", false):
		_asking = "again"
		Captions.say(self, "You are in bed 7 already." if is_admitted() else "Back so soon. Bed 7 is still warm.", 30.0)
		Captions.offer(self, ["Start again, with an empty chart", "Keep my chart, and fill in a new form", "Leave it"])
	else:
		_ask()


func _end() -> void:
	_asking = ""
	Captions.hush(self)
	if not is_busy:
		_rest_pen()


func _on_pressed(event: InputEvent) -> void:
	var pick := Captions.picked(event)
	if pick >= 0:
		answer(pick)


func _question() -> Dictionary:
	for question: Dictionary in HospitalFront.data().form:
		if not answers.has(question.id):
			return question
	return {}


func _ask() -> void:
	var question := _question()
	if question.is_empty():
		_admit()
		return
	_asking = question.id
	Captions.say(self, "\n" + String(question.asks).capitalize().replace(" To ", " to ") + ("?" if question.id == "feeling" else ""), 60.0)
	Captions.offer(self, question.answers)


func _again(pick: int) -> void:
	if pick < 0 or pick > 2:
		return
	Captions.offer(self, [])
	if pick == 2:
		_station.leave()
		return
	if pick == 0:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.clear_chart()
	var kept := HospitalFront.memory(self)
	kept["front_admitted"] = false
	kept["front_discharged"] = false
	answers.clear()
	sound("page", Vector3.ZERO, -8.0)
	_draw()
	_ask()


## The stamp comes down on the wristband, the band goes on, and the chart is handed over.
func _admit() -> void:
	is_busy = true
	_asking = ""
	_rest_pen()
	var kept := HospitalFront.memory(self)
	kept["front_form"] = answers.duplicate()
	kept["front_admitted"] = true
	_draw()
	_band = _wristband()
	_band.position = Vector3(0.0, 0.02, 0.13)
	sound("rustle", _band.position, -14.0, 1.4)
	var home := _stamp.position
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_stamp, "position", _band.position + Vector3(0.03, 0.09, 0), 0.4)
	move.tween_property(_stamp, "position:y", 0.022, 0.09)
	move.tween_callback(func() -> void:
		sound("hotel_stamp", _band.position, -5.0)
		(_band.get_node(^"Mark") as Node3D).show())
	move.tween_interval(0.3)
	move.tween_property(_stamp, "position", home, 0.45)
	await move.finished
	Captions.say(self, "It fits. They always do.")
	var on := create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	on.tween_property(_band, "position", Vector3(-0.1, 0.3, 0.3), 0.8)
	on.tween_property(_band, "rotation", Vector3(0.6, 0.8, 0), 0.8)
	await on.finished
	_band.queue_free()
	is_busy = false
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.tell(&"admitted")
		hospital.page("hospital_front/admitted")
	fact("hospital_admitted")
	if _station.in_use():
		var player := _station.player
		_station.leave()
		hand_over(player)


## Gives the player the chart.
func hand_over(player: Player) -> void:
	if not Hands.has(self, HospitalFrontChart.NAME):
		sound("clink", Vector3(0, 0.05, 0), -16.0, 0.7)
		Hands.of(player).take(HospitalFrontChart.clipboard())
	Hands.of(player).describe()


func _recall() -> void:
	answers.clear()
	if is_admitted() or HospitalFront.memory(self).get("front_discharged", false):
		var form: Dictionary = HospitalFront.memory(self).get("front_form", {})
		for id: String in form:
			answers[id] = int(form[id])
	_draw()


func _draw() -> void:
	if _paper != null:
		_paper.queue_free()
	var sheet := HospitalFront.form_doc(answers)
	var mesh := QuadMesh.new()
	mesh.size = OfficePaper.size_of(sheet)
	_paper = MeshInstance3D.new()
	_paper.rotation.x = -PI / 2.0
	_paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_sheet.add_child(_paper)
	mesh.material = OfficePaper.page_material(_paper, sheet)
	_paper.mesh = mesh
	_station.prompt = "Your form" if is_admitted() else "Fill in the form"


func _rest_pen() -> void:
	_pen.position = Vector3(0.165, 0.006, 0.09)
	_pen.rotation = Vector3(-PI / 2.0, 0.12, 0)


## A paper band, curled as it comes off the roll.
func _wristband() -> Node3D:
	var band := pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	var outline := PackedVector2Array()
	for side: int in 2:
		for i: int in 13:
			var along := (i if side == 0 else 12 - i) / 12.0
			outline.append(Vector2(-0.1 + 0.2 * along, 0.018 * pow(absf(along - 0.5) * 2.0, 3.0) + (0.0 if side == 0 else 0.0012)))
	made.prism(outline, 0.022, Vector3.ZERO, HospitalFront.PAPER)
	HospitalFront.still(band, made)
	words("BED 7", 0.012, Vector3(-0.035, 0.003, 0), Color("2a2622"), "typed", band).rotation.x = -PI / 2.0
	var mark := words("HALE", 0.014, Vector3(0.03, 0.003, 0), Color("17307f"), "bold", band)
	mark.name = "Mark"
	mark.rotation = Vector3(-PI / 2.0, 0.12, 0)
	mark.hide()
	return band
