extends Prop
## Form 47-A, in triplicate, and the stamps to make it official. The answers
## end up on the visitor's badge.

const PAPER := Vector2(0.3, 0.4)
const PIXELS := Vector2i(600, 800)
const AT := Vector3(-0.35, 1.034, 0.12)
const STAMPS: Array[Array] = [["NOTED", "24407e"], ["PENDING", "8a5a18"], ["UNDERSTOOD", "1d5a40"], ["AS EXPECTED", "9c2a22"]]
const RACK := Vector3(0.18, 1.03, 0.05)

## Which answer each question has, or -1.
var picked: Array[int] = []
var marks: Array = [] # [stamp, x, y, turn] in pixels of the form.

var _questions: Array = []
var _line := 0
var _art: BackRoomArt
var _station: PropStation
var _stamps: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	remember()
	_questions = SecurityThings.file("intake").questions
	for i: int in _questions.size():
		picked.append(-1)
	var page := pivot(AT)
	page.rotation.x = -PI / 2.0
	_art = BackRoomArt.add(page, PIXELS, PAPER, Vector3.ZERO, _paint, 0.12)
	box(Vector3(PAPER.x + 0.002, 0.003, PAPER.y + 0.002), AT + Vector3(0.004, -0.0025, -0.003), "#e8a8a0 r0.8")
	_station = station("Fill in the form", "[W] [S]  Question     [A] [D]  Answer     [1] - [4]  Stamp     [F]  Tear off the pink copy", Vector3(0.36, 0.06, 0.46), AT, AT + Vector3(0, 0.35, 0.08), AT + Vector3(0, 0, -0.012))
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_art.repaint)
	_station.finished.connect(_art.repaint)
	for i: int in STAMPS.size():
		var stamp := pivot(RACK + Vector3(i * 0.13, 0, 0))
		lathe([Vector2(0.03, 0), Vector2(0.03, 0.016), Vector2(0.01, 0.022), Vector2(0.008, 0.045), Vector2(0.017, 0.062), Vector2(0.018, 0.078), Vector2(0.01, 0.09), Vector2(0, 0.092)], Vector3.ZERO, "#4a2412 r0.3", stamp)
		words(STAMPS[i][0], 0.012, RACK + Vector3(i * 0.13, 0.002, 0.055), Color("20262a"), "sign").rotation.x = -PI / 2.0
		handle("Stamp it " + String(STAMPS[i][0]).to_lower(), Vector3(0.1, 0.12, 0.1), RACK + Vector3(i * 0.13, 0.05, 0), func(_player: Player) -> void: stamp_it(i)).name = "Stamp%d" % (i + 1)
		_stamps.append(stamp)


func capture() -> Variant:
	return {"picked": picked, "marks": marks}


func restore(state: Variant) -> void:
	var saved: Array = state.get("picked", [])
	for i: int in mini(saved.size(), picked.size()):
		picked[i] = clampi(int(saved[i]), -1, (_questions[i].answers as Array).size() - 1)
	marks = state.get("marks", [])
	_art.repaint()


func is_filled() -> bool:
	return -1 not in picked


func answer(question: int, step: int) -> void:
	var many: int = (_questions[question].answers as Array).size()
	picked[question] = 0 if picked[question] < 0 and step > 0 else posmod(maxi(picked[question], 0) + step, many)
	sound("pen_scratch", AT, -14.0, randf_range(1.0, 1.2))
	var intake := SecurityIntake.of(self)
	intake.answers[_questions[question].id] = _questions[question].answers[picked[question]]
	if _questions[question].has("remarks"):
		var remark: String = _questions[question].remarks[picked[question]]
		if not remark.is_empty():
			Captions.say(self, remark)
	_check()


func stamp_it(which: int) -> void:
	if _busy:
		return
	_busy = true
	var home := RACK + Vector3(which * 0.13, 0, 0)
	var spot := Vector2(randf_range(150, 450), randf_range(560, 730))
	var goal := AT + Vector3((spot.x / PIXELS.x - 0.5) * PAPER.x, 0.002, (spot.y / PIXELS.y - 0.5) * PAPER.y)
	var go := create_tween().set_trans(Tween.TRANS_SINE)
	go.tween_property(_stamps[which], "position", goal + Vector3.UP * 0.1, 0.18)
	go.tween_property(_stamps[which], "position", goal, 0.07)
	await go.finished
	sound("rubber_stamp", goal, -4.0, randf_range(0.92, 1.05))
	marks.append([which, roundi(spot.x), roundi(spot.y), snappedf(randf_range(-0.25, 0.25), 0.01)])
	if marks.size() > 9:
		marks.pop_front()
	_check()
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(_stamps[which], "position", goal + Vector3.UP * 0.1, 0.1)
	back.tween_property(_stamps[which], "position", home, 0.2)
	await back.finished
	_busy = false


func _check() -> void:
	_art.repaint()
	if is_filled() and not marks.is_empty():
		var intake := SecurityIntake.of(self)
		if &"form" not in intake.done:
			intake.finish(&"form")
			Captions.say(self, "The form is satisfied.")


func _tear() -> void:
	var player := _station.player
	var copy_picked := picked.duplicate()
	var copy_marks := marks.duplicate(true)
	_station.leave()
	var held := Held.new(&"form_copy", "Pink copy", Vector3(0.21, 0.004, 0.28))
	var page := Node3D.new()
	page.rotation.x = -PI / 2.0
	held.add_child(page)
	BackRoomArt.add(page, PIXELS, Vector2(0.21, 0.28), Vector3(0, 0, 0.002), func(canvas: Control) -> void: _draw_form(canvas, copy_picked, copy_marks, -1, Color("f0b8b0"), "PINK: YOURS TO KEEP"), 0.12)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.14, -0.16, -0.36))
	held.data = {"metal": false}
	held.verb = "Read"
	held.on_use = func(reader: Player) -> void: Captions.say(reader, "At the bottom, very small: this copy has been kept.")
	sound("page", AT, -4.0, 0.8)
	Hands.of(player).take(held)
	picked.fill(-1)
	marks = []
	_line = 0
	_art.repaint()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_line = posmod(_line + (-1 if event.is_action_pressed(&"forward") else 1), _questions.size())
		_art.repaint()
	elif event.is_action_pressed(&"left"):
		answer(_line, -1)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"fire") and _station.is_held():
		answer(_line, 1)
	elif event.is_action_pressed(Hands.USE) and event is not InputEventMouseButton:
		_tear()
	else:
		var which := Captions.picked(event)
		if which >= 0 and which < STAMPS.size():
			stamp_it(which)


func _paint(canvas: Control) -> void:
	_draw_form(canvas, picked, marks, _line if _station != null and _station.in_use() else -1, Color("efe8d2"), "WHITE: OURS")


func _draw_form(canvas: Control, chosen: Array, stamped: Array, line: int, paper: Color, foot: String) -> void:
	var ink := Color("22302c")
	canvas.draw_rect(Rect2(Vector2.ZERO, PIXELS), paper)
	BackRoomArt.write(canvas, "BUILDING SECURITY", Vector2(40, 42), 34, ink, "sign", false)
	BackRoomArt.write(canvas, "47-A", Vector2(480, 42), 34, Color("8c2f22"), "sign", false)
	canvas.draw_line(Vector2(36, 72), Vector2(564, 72), ink, 3.0)
	for i: int in _questions.size():
		var y := 106.0 + i * 72.0
		if i == line:
			canvas.draw_rect(Rect2(28, y - 22, 544, 66), Color(0.88, 0.63, 0.25, 0.3))
		BackRoomArt.write(canvas, _questions[i].ask, Vector2(40, y), 23, ink, "typed", false)
		canvas.draw_line(Vector2(40, y + 42), Vector2(560, y + 42), ink.lerp(paper, 0.5), 1.5)
		if int(chosen[i]) >= 0:
			BackRoomArt.write(canvas, _questions[i].answers[chosen[i]], Vector2(70, y + 22), 36, Color("25356b"), "hand", false)
	canvas.draw_rect(Rect2(36, 548, 528, 200), ink.lerp(paper, 0.6), false, 2.0)
	BackRoomArt.write(canvas, "OFFICIAL USE. YOU MAY.", Vector2(300, 566), 18, ink.lerp(paper, 0.4), "typed")
	BackRoomArt.write(canvas, foot, Vector2(300, 774), 20, ink, "typed")
	for mark: Array in stamped:
		var color := Color(String(STAMPS[int(mark[0])][1]), 0.8)
		canvas.draw_set_transform(Vector2(mark[1], mark[2]), float(mark[3]))
		var wide: float = 26.0 + String(STAMPS[int(mark[0])][0]).length() * 18.0
		canvas.draw_rect(Rect2(-wide / 2.0, -24, wide, 48), color, false, 4.0)
		BackRoomArt.write(canvas, STAMPS[int(mark[0])][0], Vector2.ZERO, 32, color, "bold")
	canvas.draw_set_transform(Vector2.ZERO, 0.0)
