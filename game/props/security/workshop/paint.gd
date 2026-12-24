class_name SecurityPaintCorner
extends Prop
## Where domes are painted to match their ceilings, so that nobody minds them.
## Three tins, a sample board, and a dome that ought to disappear against it.

const TINS: Array[String] = ["BRICK", "MOSS", "SLATE"]
const TIN_COLORS: Array[String] = ["#a5402c r0.35", "#4f7a3c r0.35", "#35517a r0.35"]
const BOARD := Vector3(-0.3, 1.52, -0.02)
const NEAR := 0.05
const RATE := 0.22

var ceiling := 0
var mix: Array = [0.5, 0.5, 0.5]
var tin := 0
## Names of the ceilings already done.
var matched: Array = []

var _ceilings: Array = []
var _station: PropStation
var _board_paint: StandardMaterial3D
var _dome_paint: StandardMaterial3D
var _levels: Array[Node3D] = []
var _name: Label3D
var _score: Label3D
var _arrow: Node3D
var _dry: Array[Node3D] = []


func _ready() -> void:
	remember()
	_ceilings = Building.read_json("res://data/security/workshop.json").ceilings
	_board_paint = Blocks.paint("#ffffff r0.85").duplicate() as StandardMaterial3D
	_dome_paint = Blocks.paint("#ffffff r0.8").duplicate() as StandardMaterial3D
	var tilted := pivot(BOARD)
	tilted.rotation.x = deg_to_rad(-52) # So that it is seen from below, as a ceiling is.
	(box(Vector3(0.78, 0.012, 0.6), Vector3.ZERO, "#ffffff", tilted).mesh as BoxMesh).material = _board_paint
	_make_dome(tilted, _dome_paint, 2.0)
	for i: int in 3:
		var x := -0.62 + i * 0.32
		cylinder(0.075, 0.15, Vector3(x, 0.995, 0.16), "#b9bdb8 r0.35 m0.7")
		cylinder(0.068, 0.004, Vector3(x, 1.069, 0.16), TIN_COLORS[i])
		words(TINS[i], 0.026, Vector3(x, 1.02, 0.2365), Color("1c2422"), "sign")
		box(Vector3(0.09, 0.012, 0.002), Vector3(x, 0.965, 0.2355), "#1a1c1b r0.6")
		var level := pivot(Vector3(x, 0.965, 0.237))
		box(Vector3(0.006, 0.026, 0.003), Vector3.ZERO, "#ffb84a r0.4 g0.8", level)
		_levels.append(level)
	_name = words("", 0.05, Vector3(0.5, 1.68, -0.24), Color("e8e0c6"), "sign")
	_score = words("", 0.042, Vector3(0.5, 1.58, -0.24), Color("e0a040"), "sign_light")
	_arrow = pivot(Vector3(0, 1.13, 0.17))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.022, 0.034), Vector2(0.022, 0.034), Vector2(0, 0)]), 0.008, Blocks.material("#ffb84a r0.4 g1.6")), Vector3.ZERO, _arrow)
	_arrow.hide()
	for i: int in _ceilings.size():
		var spot := pivot(Vector3(0.28 + (i % 5) * 0.115, 1.42 - (i / 5) * 0.2, -0.17))
		_make_dome(spot, Blocks.material(String(_ceilings[i].color) + " r0.8"), 0.75)
		_dry.append(spot)
	_station = station("Match a dome to its ceiling", "", Vector3(1.6, 0.8, 0.5), Vector3(0, 1.3, 0.0), Vector3(0.0, 1.45, 1.1), Vector3(0.0, 1.33, 0.0))
	_station.field_of_view = 54.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_arrow.show()
		_choose(tin)
		set_process(true))
	_station.finished.connect(func() -> void:
		_arrow.hide()
		set_process(false))
	set_process(false)
	_show()


func _make_dome(parent: Node3D, paint: Material, grow: float) -> void:
	var holder := pivot(Vector3(0, -0.006, 0), parent)
	holder.scale = Vector3.ONE * grow
	part(Shapes.lathe(PackedVector2Array([Vector2(0.044, -0.021), Vector2(0.056, -0.021), Vector2(0.062, -0.012), Vector2(0.062, 0.0)]), paint, 24), Vector3.ZERO, holder)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.066), Vector2(0.02, -0.063), Vector2(0.036, -0.052), Vector2(0.044, -0.036), Vector2(0.046, -0.02)]), Blocks.material("#0b0d10 r0.12 m0.2"), 24), Vector3.ZERO, holder)


func wanted() -> Color:
	return Color(String(_ceilings[ceiling].color))


## How far off the paint is, in the worst of its three parts.
func error() -> float:
	var goal := wanted()
	return maxf(absf(goal.r - float(mix[0])), maxf(absf(goal.g - float(mix[1])), absf(goal.b - float(mix[2]))))


func match_percent() -> int:
	return roundi(100.0 * clampf(1.0 - error() * 1.6, 0.0, 1.0))


## Paints the dome for good, if it is near enough.
func finish() -> bool:
	if error() > NEAR:
		var goal := wanted()
		var worst := 0
		for i: int in 3:
			if absf(goal[i] - float(mix[i])) > absf(goal[worst] - float(mix[worst])):
				worst = i
		Captions.say(self, "People would look up. %s %s." % ["More" if goal[worst] > float(mix[worst]) else "Less", TINS[worst].to_lower()])
		sound("security_workshop_click", BOARD, -6.0, 0.7)
		return false
	var title: String = _ceilings[ceiling].name
	if not title in matched:
		matched.append(title)
	sound("security_workshop_stamp", BOARD, -5.0)
	Captions.say(self, "All ten. The building has never looked emptier." if matched.size() == _ceilings.size() else "%s. You have to know it is there." % title)
	next()
	return true


func next() -> void:
	for i: int in _ceilings.size(): # The next one not done yet, or simply the next.
		ceiling = (ceiling + 1) % _ceilings.size()
		if not String(_ceilings[ceiling].name) in matched:
			break
	mix = [0.5, 0.5, 0.5]
	_show()


func _choose(which: int) -> void:
	tin = posmod(which, 3)
	_arrow.position.x = -0.62 + tin * 0.32
	_station.say_hint("[A] [D]  Tin      [W] [S]  More or less      [Space]  Paint it      [Q]  Another ceiling")


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		_choose(tin + 1)
		sound("security_workshop_click", BOARD, -14.0, 1.4)
	elif event.is_action_pressed(&"left"):
		_choose(tin - 1)
		sound("security_workshop_click", BOARD, -14.0, 1.4)
	elif event.is_action_pressed(&"fire"):
		finish()
	elif event.is_action_pressed(&"extra"):
		next()


func _process(delta: float) -> void:
	var push := -_station.stick().y
	if absf(push) > 0.3:
		mix[tin] = clampf(float(mix[tin]) + push * RATE * delta, 0.0, 1.0)
		_show()


func _show() -> void:
	_board_paint.albedo_color = wanted()
	_dome_paint.albedo_color = Color(mix[0], mix[1], mix[2])
	for i: int in 3:
		_levels[i].position.x = -0.62 + i * 0.32 + (float(mix[i]) - 0.5) * 0.09
	_name.text = String(_ceilings[ceiling].name).to_upper()
	_score.text = "Match  %d%%" % match_percent()
	for i: int in _dry.size():
		_dry[i].visible = String(_ceilings[i].name) in matched


func capture() -> Dictionary:
	return {"ceiling": ceiling, "mix": mix.duplicate(), "matched": matched.duplicate()}


func restore(state: Dictionary) -> void:
	ceiling = int(state.get("ceiling", 0)) % _ceilings.size()
	var was: Array = state.get("mix", [])
	if was.size() == 3:
		mix = [float(was[0]), float(was[1]), float(was[2])]
	matched = (state.get("matched", []) as Array).duplicate()
	_show()
