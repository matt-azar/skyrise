extends Prop
## A small safe with a wheel each for the month, the day and the year. It was set to
## the best day of Mr. Marchbanks's life, which is on a poster over his filing.

const ANSWER: Array[int] = [5, 30, 24]
const LEAST: Array[int] = [1, 1, 0]
const MOST: Array[int] = [12, 31, 99]
const CALLED: Array[String] = ["Month", "Day", "Year"]

var shown: Array = [9, 4, 61]
var is_known := false
var is_open := false

var _station: PropStation
var _door: Node3D
var _numbers: Array[Label3D] = []
var _mark: MeshInstance3D
var _lever: Node3D
var _pull: Interactable
var _papers: Array[Document] = []
var _picked := 0
var _wait := 0.0
var _held := 0.0


func _ready() -> void:
	remember()
	_door = pivot(Vector3(-0.27, 0.445, 0.25))
	var art := BowlingAssembly.new()
	var middle := Vector3(0.27, 0, 0)
	art.rounded(Vector3(0.535, 0.62, 0.05), 0.012, middle + Vector3(0, 0, 0.0), "#2a3752 r0.45 m0.3")
	art.rounded(Vector3(0.45, 0.53, 0.012), 0.006, middle + Vector3(0, 0, 0.026), "#33425f r0.45 m0.3")
	art.text("CLOUD PIER", 0.05, middle + Vector3(0, 0.19, 0.033), "#c49a45 r0.4", "sign")
	art.text("PROPRIETOR", 0.022, middle + Vector3(0, 0.145, 0.033), "#c49a45 r0.4", "sign")
	art.rounded(Vector3(0.36, 0.15, 0.016), 0.006, middle + Vector3(0, 0.03, 0.034), "#a8874a r0.35 m0.85")
	for i: int in 3:
		var at := middle + Vector3(-0.115 + i * 0.115, 0.028, 0.043)
		art.box(Vector3(0.082, 0.062, 0.001), at, "#17130f r0.6")
		art.text(["MONTH", "DAY", "YEAR"][i], 0.014, at + Vector3(0, 0.044, 0), "#2a1c12 r0.6", "sign")
		_numbers.append(words("", 0.05, at + Vector3(0, 0, 0.002), Color("efe2c0"), "typed", _door))
	part(art.build(), Vector3.ZERO, _door)
	_mark = box(Vector3(0.082, 0.005, 0.003), Vector3.ZERO, "#e0713a g1.5", _door)
	_mark.hide()
	_lever = pivot(middle + Vector3(0, -0.14, 0.036), _door)
	var bar := BowlingAssembly.new()
	bar.cylinder(0.026, 0.02, Vector3(0, 0, 0.008), "#a8874a r0.35 m0.85", Vector3(90, 0, 0))
	for i: int in 3:
		var way := Vector3(sin(TAU * i / 3.0), cos(TAU * i / 3.0), 0)
		bar.tube([Vector3(0, 0, 0.018), way * 0.075 + Vector3(0, 0, 0.03)], 0.007, "#a8874a r0.35 m0.85")
		bar.ball(Vector3.ONE * 0.022, way * 0.075 + Vector3(0, 0, 0.03), "#17130f r0.4")
	part(bar.build(), Vector3.ZERO, _lever)
	_station = station("Try the safe", "[A] [D]  Wheel      [W] [S]  Turn      [Space]  Pull the handle      [Esc]  Leave", Vector3(0.5, 0.58, 0.08), Vector3(0, 0.445, 0.27), Vector3(0, 0.62, 0.86), Vector3(0, 0.43, 0.27))
	_station.name = "Wheels"
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		_pick(0)
		_wait = 0.4
		set_process(true))
	_station.finished.connect(func() -> void:
		_mark.hide()
		set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			_pick(_picked - 1)
		elif event.is_action_pressed(&"right"):
			_pick(_picked + 1)
		elif event.is_action_pressed(&"fire") and _station.is_held():
			pull())
	_pull = handle("Open the safe", Vector3(0.5, 0.58, 0.07), Vector3(0.27, 0, 0.03), func(_player: Player) -> void: _swing(not is_open), _door)
	_pull.name = "Door"
	for i: int in 2:
		var paper := Document.new()
		paper.name = ["Ticket", "Letter"][i]
		paper.text = "pier_story/" + ["last_ticket", "safe_letter"][i]
		paper.position = [Vector3(-0.17, 0.44, 0.13), Vector3(0.08, 0.44, 0.09)][i]
		paper.rotation.y = [0.2, -0.08][i]
		add_child(paper)
		_papers.append(paper)
	set_process(false)
	_show()
	PierStoryModels.fade(self, 14.0)


func capture() -> Variant:
	return {"shown": shown, "known": is_known, "open": is_open}


func restore(state: Variant) -> void:
	shown = (state["shown"] as Array).map(func(number: float) -> int: return int(number))
	is_known = bool(state["known"])
	is_open = bool(state["open"])
	_door.rotation.y = -1.95 if is_open else 0.0
	_show()


func _show() -> void:
	for i: int in 3:
		_numbers[i].text = "%02d" % int(shown[i])
	PierStoryModels.allow(_pull, is_known)
	_pull.prompt = "Close the safe" if is_open else "Open the safe"
	_station.enabled = not is_known
	_station.collision_layer = 0 if is_known else Interactable.LAYER
	for paper: Document in _papers:
		PierStoryModels.allow(paper, is_open)


func _pick(to: int) -> void:
	_picked = posmod(to, 3)
	_mark.show()
	_mark.position = Vector3(0.155 + _picked * 0.115, -0.012, 0.045)


## Turns while held: slowly at first, then faster.
func _process(delta: float) -> void:
	var way := -signf(snappedf(_station.stick().y, 1.0))
	_wait -= delta
	if way == 0.0:
		_held = 0.0
		_wait = minf(_wait, 0.0)
		return
	_held += delta
	if _wait > 0.0:
		return
	_wait = 0.28 if _held < 0.3 else 0.05 if _held > 1.6 else 0.12
	turn(_picked, int(way))


func turn(wheel: int, by: int) -> void:
	var count := MOST[wheel] - LEAST[wheel] + 1
	shown[wheel] = LEAST[wheel] + posmod(int(shown[wheel]) - LEAST[wheel] + by, count)
	sound("pier_story_wheel_tick", _door.position, -8.0, randf_range(0.95, 1.05))
	_show()


func pull() -> void:
	for i: int in 3:
		if int(shown[i]) != ANSWER[i]:
			sound("pier_story_stuck", _door.position, -5.0)
			var tween := create_tween()
			tween.tween_property(_lever, "rotation:z", -0.12, 0.05)
			tween.tween_property(_lever, "rotation:z", 0.0, 0.1)
			return
	is_known = true
	fact("pier_safe")
	_station.leave()
	create_tween().tween_property(_lever, "rotation:z", -1.4, 0.4)
	_swing(true)


func _swing(on: bool) -> void:
	is_open = on
	sound("pier_story_door", _door.position, -4.0, 1.0 if on else 1.1)
	create_tween().tween_property(_door, "rotation:y", -1.95 if on else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	_show()
