class_name CasinoShowDesk
extends Prop
## The stage manager's desk, where the midnight show is run. A paper roll of cues moves under
## a brass pointer, and six levers throw them. There is one in the wing and one in the booth.
##
## The operator stands at +Z.

const PANEL := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.75471, -0.65606), Vector3(0, 0.65606, 0.75471)), Vector3(0, 1.0, 0.02)) # Leans back.
const SPEED := 0.075 ## Paper, metres a second.
const POINTER := -0.3 ## Where on the paper it is now.
const EDGE := 0.41
const COLORS: Array[String] = ["#c8452f", "#e8b04a", "#2fa39b", "#d8467e", "#ecdcb6", "#ff9a3a"]

@export var eye := Vector3(0, 1.68, 0.72) ## Where the operator looks from,
@export var focus := Vector3(0, 0.9, -1.6) ## and at.

var _station: PropStation
var _levers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _slips: Array[Node3D] = []
var _go: MeshInstance3D
var _verdict: Label3D
var _stage: CasinoShowStage
var _said := ""
var _shown := 0.0


func _ready() -> void:
	var face := pivot(Vector3.ZERO)
	face.transform = PANEL
	rounded(Vector3(1.04, 0.5, 0.03), 0.012, Vector3(0, 0.135, -0.012), "walnut", face)
	rounded(Vector3(0.98, 0.44, 0.01), 0.004, Vector3(0, 0.135, 0.002), "#24303a r0.4 m0.3", face)
	for i: int in 6:
		var x := -0.4 + i * 0.16
		var lever := pivot(Vector3(x, 0.035, 0.0), face)
		tube([Vector3.ZERO, Vector3(0, 0, 0.085)], 0.007, "chrome", lever)
		ball(0.019, Vector3(0, 0, 0.095), COLORS[i] + " r0.3", lever)
		_levers.append(lever)
		words(str(i + 1), 0.036, Vector3(x - 0.045, 0.104, 0.0075), Color("f3d38c"), "sign", face)
		words(CasinoShowCues.LEVERS[i], 0.026, Vector3(x, -0.03, 0.0075), Color("ecdcb6"), "sign", face)
		_lamps.append(ball(0.011, Vector3(x, 0.105, 0.008), "#4a3820 r0.4", face))
	# The paper, and the pointer over it.
	box(Vector3(EDGE * 2.0, 0.15, 0.002), Vector3(0, 0.215, 0.007), "#efe6cc r0.8", face)
	box(Vector3(0.004, 0.17, 0.004), Vector3(POINTER, 0.215, 0.018), "#c8352a g0.8", face)
	for x: float in [-EDGE - 0.02, EDGE + 0.02]:
		cylinder(0.02, 0.17, Vector3(x, 0.215, 0.012), "chrome", face)
	for i: int in 5:
		var slip := pivot(Vector3(0, 0.215, 0.009), face)
		box(Vector3(0.0025, 0.13, 0.001), Vector3.ZERO, "#2a2622 r0.8", slip)
		var number := words("", 0.055, Vector3(0.028, 0.028, 0.001), Color("a03028"), "sign", slip)
		number.name = "Number"
		var what := words("", 0.022, Vector3(0.012, -0.03, 0.001), Color("26241f"), "typed", slip)
		what.name = "What"
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		slip.visible = false
		_slips.append(slip)
	_go = ball(0.02, Vector3(POINTER, 0.315, 0.012), "#23402a r0.4", face)
	_verdict = words("THE MIDNIGHT SHOW", 0.03, Vector3(0.04, 0.318, 0.008), Color("ffe2a4"), "sign_light", face)
	_station = station("Run the midnight show", "", Vector3(1.1, 0.5, 0.45), Vector3(0, 1.05, 0.05), eye, focus)
	_station.field_of_view = 72.0
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void:
		if _stage != null and not _stage.is_on():
			set_process(false))
	_station.pressed.connect(_on_pressed)
	set_process(false)
	FloorManager.when_complete(_find)


func _find() -> void:
	_stage = CasinoShowStage.of(self)
	if _stage == null:
		return
	_stage.cued.connect(_on_cued)
	_stage.began.connect(func(_by_hand: bool) -> void: set_process(true))
	_stage.ended.connect(func(_by_hand: bool) -> void:
		_verdict.text = "BEST NIGHT  %d%%" % int(Casino.book(self, "show").get("best", 0))
		_clear())


## Goes to just after a cue, for pictures.
func rehearse(cue: float) -> void:
	_stage.skip_to(int(cue))


func _sit() -> void:
	set_process(true)
	_said = ""
	if _stage.is_on() and not _stage.called: # The tape hands over.
		_stage.called = true
		_station.say_hint("The tape lets go. It's yours.")


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if event.is_action_pressed(&"fire"):
		if _stage.is_on():
			_throw(-1)
		else:
			_stage.begin(true)
			_said = ""
	elif picked >= 0 and picked < 6:
		_throw(picked)


## Pulls a lever, or whichever is next.
func _throw(lever: int) -> void:
	var which := lever
	if _stage.is_on():
		if _stage.next < CasinoShowCues.SHEET.size() and lever < 0:
			which = int(CasinoShowCues.SHEET[_stage.next][2])
		if _stage.go(lever) == &"":
			_verdict.text = "NOT YET"
			_shown = 1.2
	elif lever >= 0:
		var done := _stage.nudge(lever)
		_said = "%s:  %s      [1]-[6]  Levers      [Space]  Start the show" % [CasinoShowCues.LEVERS[lever], done.get_slice(":", 1)]
		_station.say_hint(_said)
	if which >= 0:
		sound("casino_show_lever", _levers[which].position + Vector3(0, 1.0, 0.05), -8.0)
		_swing(which)


func _swing(which: int) -> void:
	var tween := create_tween()
	tween.tween_property(_levers[which], "rotation:x", 0.75, 0.08)
	tween.tween_property(_levers[which], "rotation:x", -0.35, 0.35).set_trans(Tween.TRANS_BACK)


func _on_cued(cue: int, how: StringName) -> void:
	_verdict.text = {&"spot_on": "ON THE BUTTON", &"good": "GOOD", &"covered": "COVERED"}[how]
	_shown = 1.6
	if how == &"covered" or not _stage.called:
		_swing(int(CasinoShowCues.SHEET[cue][2]))


func _process(delta: float) -> void:
	_shown -= delta
	if _shown <= 0.0 and _stage.is_on():
		_verdict.text = "%d TABLES" % _stage.tables_lit
	if not _stage.is_on():
		if _station.in_use() and _said.is_empty():
			_said = "[Space]  Start the show      [1]-[6]  Try the levers"
			_station.say_hint(_said)
		if not _station.in_use():
			set_process(false)
		return
	var next := _stage.next
	var wait := CasinoShowCues.time_of(next) - _stage.clock if next < CasinoShowCues.SHEET.size() else INF
	for i: int in _slips.size():
		var cue := next - 1 + i
		var slip := _slips[i]
		var x := POINTER + (CasinoShowCues.time_of(cue) - _stage.clock) * SPEED if cue >= 0 and cue < CasinoShowCues.SHEET.size() else INF
		slip.visible = x > -EDGE and x < EDGE - 0.07
		if slip.visible:
			slip.position.x = x
			var line := CasinoShowCues.SHEET[cue]
			var number := slip.get_node(^"Number") as Label3D
			if number.text != str(int(line[2]) + 1):
				number.text = str(int(line[2]) + 1)
			var what := slip.get_node(^"What") as Label3D
			if what.text != CasinoShowCues.LEVERS[int(line[2])]:
				what.text = CasinoShowCues.LEVERS[int(line[2])]
	var now := absf(wait) <= CasinoShowCues.SPOT_ON
	_go.material_override = Blocks.material("#4aff7a g3" if now else "#ffb040 g1.6" if wait < 2.5 and fmod(_stage.clock, 0.5) < 0.25 else "#23402a r0.4")
	for i: int in 6:
		var mine := next < CasinoShowCues.SHEET.size() and i == int(CasinoShowCues.SHEET[next][2]) and wait < 5.0
		_lamps[i].material_override = Blocks.material("#4aff7a g3" if mine and now else "#ffb040 g2" if mine else "#4a3820 r0.4")
	if _station.in_use() and _stage.called:
		_tell(wait)


func _tell(wait: float) -> void:
	var text := "That's the show. Listen to them."
	if wait < INF:
		var line := CasinoShowCues.SHEET[_stage.next]
		var count := "NOW" if wait < CasinoShowCues.SPOT_ON else "in %d" % ceili(wait)
		text = "[%d]  %s:  %s      %s" % [int(line[2]) + 1, CasinoShowCues.LEVERS[int(line[2])].capitalize(), line[4], count]
	if text != _said:
		if text.ends_with("NOW") or wait <= 1.0 and not _said.ends_with("in 1") and not _said.ends_with("NOW"):
			sound("casino_show_cue", Vector3(0, 1.1, 0), -14.0, 1.3 if text.ends_with("NOW") else 1.0)
		_said = text
		_station.say_hint(text)


func _clear() -> void:
	for slip: Node3D in _slips:
		slip.visible = false
	for lamp_: MeshInstance3D in _lamps:
		lamp_.material_override = Blocks.material("#4a3820 r0.4")
	_go.material_override = Blocks.material("#23402a r0.4")
	_said = ""
