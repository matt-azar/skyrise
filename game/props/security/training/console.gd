class_name SecurityExamConsole
extends Prop
## The examiner's desk. It puts the Observation Examination on the screen, takes
## answers from four buttons, and prints a certificate.

const GROUP := &"security_exam_console"
const PHOTO := Rect2(192, 92, 640, 400)
const REVEAL_SECONDS := 2.2
const SHOW_SECONDS := 2.6 # Of each picture, when something changes.
const BLANK_SECONDS := 0.55
const LIGHT := Color("e8e0c6")
const AMBER := Color("e0a040")
const GOOD := Color("7fc79c")
const BAD := Color("d8705a")

var exam: SecurityExam
var best := -1
var taken := 0
## The score on a certificate still in the tray, or -1.
var waiting := -1
var chosen := 0

var _station: PropStation
var _clock := 0.0
var _reveal := 0.0
var _screen: SecurityTrainingScreen
var _paper: Node3D
var _paper_handle: Interactable
var _buttons: Array[Node3D] = []
var _part := -1
var _no_stills := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in 4:
		var button := pivot(Vector3(-0.27 + i * 0.13, 0.985, 0.12))
		cylinder(0.034, 0.03, Vector3.ZERO, ["#a5402c r0.35", "#e0a040 r0.35", "#3f6b5c r0.35", "#e8e0c6 r0.35"][i], button)
		var label := words(str(i + 1), 0.034, Vector3(-0.27 + i * 0.13, 0.972, 0.185), LIGHT, "sign")
		label.rotation.x = -PI / 2.0
		_buttons.append(button)
	_paper = pivot(Vector3(0.36, 0.972, 0.06))
	box(Vector3(0.2, 0.002, 0.14), Vector3.ZERO, "#efe8d2 r0.8", _paper)
	box(Vector3(0.18, 0.0005, 0.005), Vector3(0, 0.0014, -0.045), "#8c3526 r0.6", _paper)
	for i: int in 3:
		box(Vector3(0.13, 0.0005, 0.003), Vector3(0, 0.0014, -0.015 + i * 0.022), "#5a5a50 r0.6", _paper)
	_paper_handle = handle("Take your certificate", Vector3(0.24, 0.1, 0.18), Vector3(0.36, 1.0, 0.06), func(player: Player) -> void: _hand_over(player))
	_station = station("Sit the examination", "", Vector3(0.62, 0.3, 0.42), Vector3(-0.1, 1.06, 0.06), Vector3(0, 2.0, 0.42), Vector3(0, 1.96, -2.4))
	_station.field_of_view = 36.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_stop)
	set_process(false)
	_show_paper()


func _begin() -> void:
	_screen = SecurityTrainingScreen.of(self)
	if _screen == null:
		return
	set_process(true)
	if exam != null and not exam.is_over() and not exam.current().is_empty():
		_ask(false) # Where they left it.
	else:
		exam = null
		_no_stills = false
		_show_title()


func _stop() -> void:
	set_process(false)
	if _screen != null:
		_screen.leave(self)


func _show_title() -> void:
	_station.say_hint("[Space]  Begin")
	_screen.show_page(self, _paint_title)


## Starts afresh. With a seed the questions are always the same.
func start(random_seed := -1) -> bool:
	exam = SecurityExam.new(SecurityNet.of(self), random_seed)
	return _next()


func _next() -> bool:
	if exam.is_over():
		_finish()
		return true
	if exam.next_question().is_empty():
		exam = null
		_no_stills = true
		_screen.show_page(self, _paint_title)
		return false
	_ask(true)
	return true


func _ask(fresh: bool) -> void:
	var asked := exam.current()
	if fresh:
		_clock = 0.0
		_reveal = 0.0
		chosen = 0
	_part = -1
	_station.say_hint("[1] - [4]  Answer")
	_screen.show_photo(self, asked.still, PHOTO, {&"middle": asked.middle, &"share": 1.0, &"way": 0, &"blank": 0.0, &"patch_area": asked.patch}, _paint_question)
	_animate()


func answer(which: int) -> void:
	if exam == null or exam.is_over() or exam.current().is_empty() or exam.current().has("given") or which >= (exam.current().answers as Array).size():
		return
	chosen = which
	var is_right := exam.answer(which, _clock)
	sound("security_training_button", _buttons[which].position, -6.0)
	sound("security_training_right" if is_right else "security_training_wrong", Vector3(0, 1.2, 0), -9.0)
	var press := create_tween()
	press.tween_property(_buttons[which], "position:y", 0.972, 0.05)
	press.tween_property(_buttons[which], "position:y", 0.985, 0.12)
	_reveal = REVEAL_SECONDS
	_station.say_hint("")
	_screen.adjust({&"share": 1.0, &"blank": 0.0, &"way": exam.current().way})
	_screen.refresh()


func _finish() -> void:
	best = maxi(best, exam.score)
	taken += 1
	waiting = exam.score
	sound("security_training_print", _paper.position, -6.0)
	fact("security/examination")
	_show_paper()
	_screen.show_page(self, _paint_result)
	_station.say_hint("[Space]  Again      [Esc]  Take your certificate")


func _on_pressed(event: InputEvent) -> void:
	if _screen == null:
		return
	if exam == null or exam.is_over():
		if event.is_action_pressed(&"fire") and not (event is InputEventKey and event.is_echo()):
			start()
		return
	if exam.current().has("given"):
		return
	var which := Captions.picked(event)
	if which >= 0 and which < 4:
		answer(which)
		return
	var was := chosen
	if event.is_action_pressed(&"right"):
		chosen |= 1
	elif event.is_action_pressed(&"left"):
		chosen &= ~1
	elif event.is_action_pressed(&"back"):
		chosen |= 2
	elif event.is_action_pressed(&"forward"):
		chosen &= ~2
	elif event.is_action_pressed(&"fire"):
		answer(chosen)
	if chosen != was:
		sound("security_training_button", Vector3(0, 1, 0), -16.0, 1.4)
		_screen.refresh()


func _process(delta: float) -> void:
	if exam == null or exam.current().is_empty() or exam.is_over() and _reveal <= 0.0:
		return
	if exam.current().has("given"):
		_reveal -= delta
		if _reveal <= 0.0:
			_next()
		return
	_clock += delta
	_animate()


func _animate() -> void:
	var asked := exam.current()
	match int(asked.kind):
		SecurityExam.Kind.FLOOR:
			if asked.has("given"):
				return
			var share := lerpf(SecurityExam.FIRST_SHARE, 1.0, clampf(_clock / SecurityExam.WIDEN_SECONDS, 0.0, 1.0) ** 1.6)
			_screen.adjust({&"share": share})
		SecurityExam.Kind.CHANGE: # The picture, nothing, the other picture, nothing.
			var turn := SHOW_SECONDS + BLANK_SECONDS
			var part_now := int(_clock / turn) * 2 + (1 if fmod(_clock, turn) > SHOW_SECONDS else 0)
			if part_now != _part and not asked.has("given"):
				_part = part_now
				_screen.adjust({&"blank": float(part_now % 2), &"way": int(asked.way) if part_now % 4 == 2 else 0})


func _paint_title(on: Control) -> void:
	BackRoomArt.write(on, "BUILDING SECURITY", Vector2(512, 84), 34, AMBER)
	BackRoomArt.write(on, "OBSERVATION EXAMINATION", Vector2(512, 158), 68, LIGHT)
	on.draw_rect(Rect2(212, 212, 600, 4), AMBER)
	if _no_stills:
		BackRoomArt.write(on, "The pictures are still being developed.", Vector2(512, 310), 42, LIGHT, "serif")
		BackRoomArt.write(on, "Please wait a moment and begin again.", Vector2(512, 368), 38, LIGHT, "serif")
		return
	BackRoomArt.write(on, "Ten questions. Every picture is from this building.", Vector2(512, 272), 38, LIGHT, "serif")
	BackRoomArt.write(on, "Answer with the four buttons, or [1] to [4].", Vector2(512, 328), 38, LIGHT, "serif")
	BackRoomArt.write(on, "Knowing sooner is worth more. Nobody has ever failed.", Vector2(512, 384), 38, LIGHT, "serif")
	BackRoomArt.write(on, "[Space]  Begin", Vector2(512, 490), 46, AMBER)
	if best >= 0:
		BackRoomArt.write(on, "Your best so far:  %d of 100" % best, Vector2(512, 566), 32, GOOD, "sign_light")


func _paint_question(on: Control) -> void:
	var asked := exam.current()
	var number := exam.questions.size()
	var words_for := "Which floor is this?"
	match int(asked.kind):
		SecurityExam.Kind.ROOM:
			words_for = "%s. Which room?" % SecurityExam.floor_name(SecurityNet.of(self).cameras[asked.camera])
		SecurityExam.Kind.CHANGE:
			words_for = "One quarter changes. Which?"
	BackRoomArt.write(on, words_for, Vector2(192, 50), _fit(words_for, "sign", 46, 660.0), LIGHT, "sign", false)
	BackRoomArt.write(on, "%d/%d" % [number, SecurityExam.COUNT], Vector2(110, 50), 40, AMBER)
	BackRoomArt.write(on, str(exam.score), Vector2(914, 50), 40, AMBER)
	on.draw_rect(PHOTO.grow(3), Color("2f4a42"), false, 5.0)
	var is_over := asked.has("given")
	if int(asked.kind) == SecurityExam.Kind.CHANGE:
		on.draw_line(PHOTO.position + Vector2(320, 0), PHOTO.position + Vector2(320, 400), Color(1, 1, 1, 0.22), 2.0)
		on.draw_line(PHOTO.position + Vector2(0, 200), PHOTO.position + Vector2(640, 200), Color(1, 1, 1, 0.22), 2.0)
		if is_over:
			var area: Vector4 = asked.patch
			on.draw_rect(Rect2(PHOTO.position + Vector2(area.x, area.y) * PHOTO.size, Vector2(area.z, area.w) * PHOTO.size), AMBER, false, 5.0)
	var answers: Array = asked.answers
	for i: int in answers.size():
		var at := Rect2(60 + (i % 2) * 460, 512 + (i / 2) * 62, 444, 54)
		var color := Color("1f3a33")
		if is_over and i == int(asked.right):
			color = Color("2f7a52")
		elif is_over and i == int(asked.given):
			color = Color("8c3a2a")
		elif not is_over and i == chosen:
			color = Color("38605a")
		on.draw_rect(at, color)
		if i == chosen:
			on.draw_rect(at, AMBER, false, 3.0)
		BackRoomArt.write(on, str(i + 1), at.position + Vector2(28, 27), 34, AMBER)
		var title := String(answers[i])
		BackRoomArt.write(on, title, at.position + Vector2(58, 27), _fit(title, "sign_light", 34, 372.0), LIGHT, "sign_light", false)


## The largest size, up to `points`, at which the words are no wider than `room`.
static func _fit(text: String, font: String, points: int, room: float) -> int:
	while points > 18 and Lettering.font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 2
	return points


func _paint_result(on: Control) -> void:
	var step := SecurityExam.grade(exam.score)
	BackRoomArt.write(on, "PENS DOWN", Vector2(512, 84), 40, AMBER)
	BackRoomArt.write(on, "%d of 100" % exam.score, Vector2(512, 190), 104, LIGHT)
	BackRoomArt.write(on, step.name, Vector2(512, 292), 60, GOOD)
	BackRoomArt.write(on, step.say, Vector2(512, 354), 34, LIGHT, "serif")
	for i: int in exam.questions.size():
		var got := int(exam.questions[i].points)
		var at := Vector2(152 + i * 80, 442)
		on.draw_circle(at, 28, Color("2f7a52") if got > 0 else Color("8c3a2a"))
		BackRoomArt.write(on, str(got), at, 30, LIGHT)
	BackRoomArt.write(on, "Your certificate is in the tray.", Vector2(512, 540), 36, AMBER, "sign_light")


func _show_paper() -> void:
	_paper.visible = waiting >= 0
	_paper_handle.enabled = waiting >= 0
	get_tree().call_group(&"security_honors", &"refresh")


func _hand_over(player: Player) -> void:
	if waiting < 0:
		return
	var held := make_certificate(waiting)
	waiting = -1
	_show_paper()
	Hands.of(player).take(held)


static func make_certificate(points: int) -> Held:
	var step := SecurityExam.grade(points)
	var held := Held.new(&"certificate", "Certificate", Vector3(0.28, 0.01, 0.2))
	held.data = {"score": points}
	held.verb = "Read"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.17, -0.17, -0.42))
	var art := BackRoomArt.add(held, Vector2i(840, 600), Vector2(0.28, 0.2), Vector3(0, 0.003, 0), _paint_certificate.bind(points), 0.25)
	art.picture().rotation.x = -PI / 2.0
	held.tree_entered.connect(art.repaint)
	held.on_use = func(player: Player) -> void:
		Captions.say(player, "Observation: %d of 100. %s. %s" % [points, step.name, step.say])
	return held


static func _paint_certificate(on: Control, points: int) -> void:
	var step := SecurityExam.grade(points)
	var ink := Color("24302c")
	on.draw_rect(Rect2(0, 0, 840, 600), Color("efe8d2"))
	on.draw_rect(Rect2(22, 22, 796, 556), Color("3f6b5c"), false, 8.0)
	on.draw_rect(Rect2(36, 36, 768, 528), Color("e0a040"), false, 3.0)
	BackRoomArt.write(on, "BUILDING SECURITY", Vector2(420, 82), 34, Color("8c3526"))
	BackRoomArt.write(on, "Certificate of Observation", Vector2(420, 150), 60, ink, "serif_bold")
	BackRoomArt.write(on, "The bearer looked at ten things and scored", Vector2(420, 220), 30, ink, "serif")
	BackRoomArt.write(on, "%d of 100" % points, Vector2(420, 296), 74, ink, "serif_bold")
	BackRoomArt.write(on, step.name, Vector2(420, 376), 48, Color("8c3526"))
	BackRoomArt.write(on, step.say, Vector2(420, 426), 28, ink, "serif")
	on.draw_circle(Vector2(140, 494), 44, Color("e0a040"))
	on.draw_arc(Vector2(140, 494), 34, 0.0, TAU, 40, Color("8c5a1c"), 3.0)
	on.draw_circle(Vector2(140, 494), 13, Color("8c5a1c"))
	BackRoomArt.write(on, "E. Pruitt", Vector2(610, 484), 62, Color("25356b"), "hand")
	on.draw_line(Vector2(460, 516), Vector2(760, 516), ink, 2.0)
	BackRoomArt.write(on, "Warden", Vector2(610, 538), 24, ink, "serif")


func capture() -> Dictionary:
	return {"best": best, "taken": taken, "waiting": waiting}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", -1))
	taken = int(state.get("taken", 0))
	waiting = int(state.get("waiting", -1))
	_show_paper()
