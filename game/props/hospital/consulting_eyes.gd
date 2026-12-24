class_name HospitalConsultingEyes
extends HospitalConsultingProp
## The eye test. The instrument is still set for Dr. Farrow's eyes. Choosing the
## better of two lenses halves what is wrong each time, so the picture that is left is
## the one the visitor made. Then a turning E that shrinks, and plates of colored dots.

const EYE := Vector3(0, 1.22, 0.42)
const FIRST_STEP := 1.25
const ROUNDS := 4
const FEET := [200, 100, 50, 30, 20, 15]
const TALL := 0.000443 # Meters of a letter for each foot of its line, seen from here.
const PLATES := "res://art/textures/hospital_consulting/plates.webp"
const PLATE_AT := Vector3(0.6, 1.24, 0.36)
## What can be answered to each plate. The first is what the number is.
const ANSWERS: Array[Array] = [["A three", "An eight", "Dots"], ["Eighty-nine", "A floor", "Thirty-nine"], ["An eye", "A fish", "It saw me first"]]
const RIGHT: Array[int] = [1, 2, 0]

var phase: StringName = &""
var power := 0.0 ## Of the lens that is in.
var wanted := 0.0
var step := FIRST_STEP
var lens := 0 ## 1 or 2, whichever is swung in.
var smallest := 400 ## The best line read so far: 20 over this.

var _chart: HospitalConsultingChart
var _blur: HospitalConsultingBlur
var _station: PropStation
var _turns := 0
var _missed := false
var _plate := -1
var _right := 0
var _looks: Array[StandardMaterial3D] = []
var _page: MeshInstance3D


func _ready() -> void:
	_station = station("Sit for the eye test", "", Vector3(0.62, 1.0, 0.75), Vector3(0, 0.95, 0.1), EYE, EYE + Vector3(0, 0.1, 6))
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	for i: int in 4:
		var look := StandardMaterial3D.new()
		look.albedo_texture = load(PLATES) as Texture2D
		look.uv1_scale = Vector3(0.5, 0.5, 1)
		look.uv1_offset = Vector3(i % 2 * 0.5, i / 2 * 0.5, 0)
		look.roughness = 0.8
		_looks.append(look)
	var stand := pivot(PLATE_AT)
	stand.transform.basis = Basis.looking_at(PLATE_AT - Vector3(0.1, 1.42, 0.0), Vector3.UP)
	var book := BowlingAssembly.new()
	book.rounded(Vector3(0.29, 0.31, 0.02), 0.006, Vector3(0, 0, -0.014), COBALT)
	for i: int in 5:
		book.box(Vector3(0.262, 0.282, 0.002), Vector3(0, 0, -0.003 + i * 0.0006), PAPER)
	book.box(Vector3(0.3, 0.014, 0.05), Vector3(0, -0.16, 0.0), BRASS)
	part(book.build(), Vector3.ZERO, stand)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.25, 0.25)
	sheet.material = _looks[0]
	_page = part(sheet, Vector3(0, 0.004, 0.0012), stand)
	Hospital.listen_to(self, "loop_hospital_consulting_heard_metal", "Eleven small lenses, resting on each other.")


func _begin() -> void:
	_round += 1
	_chart = get_tree().get_first_node_in_group(HospitalConsultingChart.GROUP) as HospitalConsultingChart
	_turns = 0
	_right = 0
	_plate = -1
	_missed = false
	smallest = 400
	wanted = randf_range(1.3, 2.3) * (1.0 if randf() < 0.5 else -1.0)
	power = 0.0
	step = FIRST_STEP
	lens = 0
	_page.material_override = _looks[0]
	phase = &"wait"
	_look_at_chart(9.6)
	_station.say_hint("[Esc]  Get up")
	if not await still_here(0.45):
		return
	_blur = HospitalConsultingBlur.new()
	add_child(_blur)
	_blur.change(wanted)
	say("eyes_start")
	if await still_here(2.4):
		start_lenses()


func _finish() -> void:
	_round += 1
	phase = &""
	if _blur != null:
		_blur.queue_free()
		_blur = null
	if _chart != null:
		_chart.hide_letter()
	Captions.offer(self, [])


func start_lenses() -> void:
	phase = &"lenses"
	_station.say_hint("[1]  Lens one     [2]  Lens two     [Space]  This one is better     [Esc]  Get up")
	look_through(1)


## Swings in lens 1 or 2 of the pair on offer.
func look_through(which: int) -> void:
	if phase != &"lenses" or lens == which:
		return
	lens = which
	sound("hospital_consulting_lens", EYE, -3.0, 1.0 if which == 1 else 1.08)
	_blur.change(power + (step if which == 1 else -step) * (1.0 if _turns % 2 == 0 else -1.0) - wanted)


## The visitor likes the lens that is in.
func choose() -> void:
	if phase != &"lenses":
		return
	power += (step if lens == 1 else -step) * (1.0 if _turns % 2 == 0 else -1.0)
	step /= 2.0
	_turns += 1
	lens = 0
	if _turns >= ROUNDS:
		_blur.change(power - wanted)
		start_letters()
		return
	say(["eyes_or_two", "eyes_and_now", "eyes_about_same"][_turns - 1])
	look_through(1)


func start_letters() -> void:
	phase = &"letters"
	_turns = 0
	say("eyes_letters")
	_look_at_window()
	_station.say_hint("[W] [A] [S] [D]  Which way do its legs point?     [Esc]  Get up")
	_next_letter()


func _next_letter() -> void:
	var way := randi() % 4
	if way == _chart.shown_way:
		way = (way + 1) % 4
	_chart.show_letter(FEET[_turns] * TALL, way)


## An answer to the E: 0 right, 1 up, 2 left, 3 down.
func answer_letter(way: int) -> void:
	if phase != &"letters":
		return
	if way == _chart.shown_way:
		smallest = FEET[_turns]
		_turns += 1
		_missed = false
		if _turns < FEET.size():
			_next_letter()
			return
	elif not _missed:
		_missed = true
		say("eyes_once_more")
		_next_letter()
		return
	_chart.hide_letter()
	start_plates()


func start_plates() -> void:
	phase = &"wait"
	say("eyes_plates")
	_blur.queue_free()
	_blur = null
	_station.field_of_view = 34.0
	_aim(PLATE_AT, Vector3(0.1, 1.42, -0.26))
	_station.say_hint("[1] - [3]  Answer     [Esc]  Get up")
	if await still_here(1.2):
		_show_plate(0)


func _show_plate(which: int) -> void:
	phase = &"plates"
	_plate = which
	_page.material_override = _looks[which]
	sound("page", PLATE_AT, -8.0)
	Captions.offer(self, ANSWERS[which])


func answer_plate(which: int) -> void:
	if phase != &"plates" or which >= 3:
		return
	Captions.offer(self, [])
	if which == RIGHT[_plate]:
		_right += 1
	if _plate < 2:
		_show_plate(_plate + 1)
		return
	phase = &"wait"
	await _wink()
	if not _station.in_use():
		return
	say("eyes_wink")
	if await still_here(4.6):
		start_last()


## The third plate shuts its eye, and opens it again.
func _wink() -> void:
	for look: int in [3, 2]:
		if await still_here(0.5 if look == 3 else 0.22):
			_page.material_override = _looks[look]
			sound("hospital_consulting_pat", PLATE_AT, -22.0, 1.6)


func start_last() -> void:
	phase = &"last"
	if _blur == null:
		_blur = HospitalConsultingBlur.new()
		add_child(_blur)
	_blur.change((power - wanted) * 0.5)
	say("eyes_last")
	_station.field_of_view = 1.9
	_station.aim(Transform3D(Basis.looking_at(_chart.last_line() - to_global(EYE), Vector3.UP), to_global(EYE)))
	_station.say_hint("[Esc]  Get up")
	write_on_chart("eyes", result())


## What goes on the chart, from what was read.
func result() -> String:
	var line := "20/%d with %s%.2f" % [smallest, "+" if power >= 0.0 else "−", absf(power)]
	if _right == 3:
		return line + ". Saw every plate, and one saw back"
	return line + (". One of the plates winked" if _right == 2 else ". Sees dots, and enjoys them")


func _pressed(event: InputEvent) -> void:
	match phase:
		&"lenses":
			var picked := Captions.picked(event)
			if picked == 0 or picked == 1:
				look_through(picked + 1)
			elif event.is_action_pressed(&"left"):
				look_through(1)
			elif event.is_action_pressed(&"right"):
				look_through(2)
			elif event.is_action_pressed(&"fire"):
				choose()
		&"letters":
			var ways: Array[StringName] = [&"right", &"forward", &"left", &"back"]
			for way: int in 4:
				if event.is_action_pressed(ways[way]):
					answer_letter(way)
					return
		&"plates":
			var picked := Captions.picked(event)
			if picked >= 0:
				answer_plate(picked)


func _look_at_chart(zoom: float) -> void:
	_station.field_of_view = zoom
	if _chart != null:
		_station.aim(Transform3D(Basis.looking_at(_chart.middle() - to_global(EYE), Vector3.UP), to_global(EYE)))


func _look_at_window() -> void:
	_station.field_of_view = 2.6
	_station.aim(Transform3D(Basis.looking_at(_chart.window() - to_global(EYE), Vector3.UP), to_global(EYE)))


func _aim(at: Vector3, from: Vector3) -> void:
	_station.aim(global_transform * Transform3D(Basis.looking_at(at - from, Vector3.UP), from))


## Goes to one part of the test, for pictures and tests.
func show_phase(which: StringName) -> void:
	_round += 1
	power = wanted + 0.05
	if _blur == null:
		_blur = HospitalConsultingBlur.new()
		add_child(_blur)
	_blur.change(0.05)
	match which:
		&"lenses":
			start_lenses()
		&"letters":
			start_letters()
			_turns = 3
			_next_letter()
		&"plates":
			_blur.queue_free()
			start_plates()
			_show_plate(2)
		&"last":
			start_last()
