class_name MobyMastheadKnots
extends Prop
## The knot board. Choose a knot and copy the sample: at each crossing the end goes over or
## under. A knot that has been tied stays on the board.
##
## The shapes come from tools/moby/masthead_knots.py, with the right answer at every crossing.

const DATA := "res://data/moby_dick/masthead_knots.json"
const ORDER: Array[String] = ["figure_eight", "reef", "bowline", "sheet_bend", "clove", "rolling"]
const CELL := Vector2(0.56, 0.6)
const MIDDLE := Vector3(0, 1.62, 0.045)
const BIG := 0.042 # Metres to one of the drawing's units.
const SAMPLE := 0.02
const THICK := 0.13
const PACE := 26.0 # Points of rope a second.
const CHOOSE := "[A] [D]  Choose a knot      [Space]  Tie it      [Esc]  Leave the board"
const USES: Dictionary[String, String] = {
	"figure_eight": "Stops a rope running out through its block.",
	"reef": "For reef points. Two ropes, one bow, no granny.",
	"bowline": "A loop that never slips and never jams.",
	"sheet_bend": "Joins a thin rope to a thick one.",
	"clove": "Two turns on a spar. Ratlines are nothing else.",
	"rolling": "Holds along a spar without sliding.",
}
const FALLS: Array[String] = ["It falls open in your hand. Look at the sample.", "That is a tangle, not a knot. Look at the sample.", "The end slides out, and is sorry. Look at the sample."]

enum Stage {CHOOSING, RUNNING, ASKING, DRAWING}

var tied: Array = []
var chosen := 0
var stage := Stage.CHOOSING
var step := 0

var _station: PropStation
var _knots: Dictionary = {}
var _works: Array[MeshInstance3D] = []
var _stills: Array[MeshInstance3D] = []
var _reach := 0.0
var _tight := 0.0
var _eye := Transform3D.IDENTITY
var _slips := 0
var _marks: Node3D
var _hemp: Material
var _tarred: Material


func _ready() -> void:
	remember()
	_knots = Building.read_json(DATA)
	_hemp = Blocks.material("#b39a6c r0.92")
	_tarred = Blocks.material("#4b3c2a r0.85")
	var art := BowlingAssembly.new()
	var oak := "#4a3524 r0.75"
	for i: int in ORDER.size():
		var at := cell(i)
		var knot: Dictionary = _knots[ORDER[i]]
		# The sample, small and neat, above the place to work.
		var sample := at + Vector3(0, 0.17, 0.006)
		art.box(Vector3(0.2, 0.15, 0.008), sample - Vector3(0, 0, 0.004), "#d8caa6 r0.9")
		for key: String in ["still_tight", "tight"]:
			if knot.has(key):
				var path: Array[Vector3] = _points(knot[key], SAMPLE)
				for k: int in path.size():
					path[k] = path[k].clamp(Vector3(-0.095, -0.07, -1), Vector3(0.095, 0.07, 1)) + sample + Vector3(0, 0, 0.007 + (0.006 if knot.pin else 0.0))
				art.tube(path, THICK * SAMPLE, "#4b3c2a r0.85" if key == "still_tight" else "#8a5a34 r0.9", 6)
		if knot.pin:
			art.cylinder(0.0035, 0.19, sample + Vector3(0, 0, 0.007), oak, Vector3(0, 0, 90), 8)
			art.cylinder(0.0095, CELL.x - 0.1, at + Vector3(0, -0.09, 0.03), oak, Vector3(0, 0, 90), 12)
			for x: float in [-1.0, 1.0]:
				art.box(Vector3(0.02, 0.03, 0.03), at + Vector3(x * (CELL.x - 0.1) / 2.0, -0.09, 0.015), oak)
		art.box(Vector3(0.24, 0.036, 0.006), at + Vector3(0, -0.262, 0.0), "#d8caa6 r0.9")
		art.text(String(knot.name), 0.026, at + Vector3(0, -0.262, 0.0035), "#2a2018 r0.9", "serif_bold")
		var work := part(null, at + Vector3(0, -0.09, 0.03))
		work.visibility_range_end = SMALL_REACH
		_works.append(work)
		var still := part(null, at + Vector3(0, -0.09, 0.03))
		still.visibility_range_end = SMALL_REACH
		_stills.append(still)
		if knot.has("still"):
			still.mesh = _rope(_points(knot.still, BIG), _tarred)
	_ivys(art)
	part(art.build(), Vector3.ZERO)
	_marks = pivot(cell(0))
	var brass := BowlingAssembly.new()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			brass.box(Vector3(0.05, 0.006, 0.004), Vector3(x * (CELL.x / 2.0 - 0.045), y * (CELL.y / 2.0 - 0.018), 0.002), "#b08a44 r0.4 m0.8")
			brass.box(Vector3(0.006, 0.05, 0.004), Vector3(x * (CELL.x / 2.0 - 0.02), y * (CELL.y / 2.0 - 0.04), 0.002), "#b08a44 r0.4 m0.8")
	part(brass.build(), Vector3.ZERO, _marks)
	_marks.hide()
	_station = station("Tie a knot", CHOOSE, Vector3(1.75, 1.2, 0.14), MIDDLE + Vector3(0, 0, 0.02), Vector3(0, 1.62, 1.12), MIDDLE)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	_show_all()
	set_process(false)


static func cell(i: int) -> Vector3:
	return MIDDLE + Vector3((i % 3 - 1) * CELL.x, (0.5 - floorf(i / 3.0)) * CELL.y, 0)


## The seventh, on a hook of its own beside the board. It has no ends.
func _ivys(art: BowlingAssembly) -> void:
	var at := Vector3(1.14, 1.62, 0.03)
	var path: Array[Vector3] = []
	for i: int in 73:
		var t := TAU * i / 72.0
		path.append(at + Vector3(sin(t) + 2.0 * sin(2.0 * t), cos(t) - 2.0 * cos(2.0 * t), -sin(3.0 * t) * 0.55) * 0.026)
	art.tube(path, 0.0065, "#ddd2b8 r0.7", 7)
	art.tube([at + Vector3(0, 0.02, -0.03), at + Vector3(0, 0.02, 0.012), at + Vector3(0, 0.035, 0.018)], 0.003, "#26282a r0.6 m0.6", 5)
	art.box(Vector3(0.11, 0.036, 0.004), at + Vector3(0, -0.13, -0.026), "#d8caa6 r0.9", Vector3(0, 0, -3))
	art.text("Ivy’s", 0.03, at + Vector3(0, -0.13, -0.0235), "#25356b r0.9", "serif_bold", Vector3(0, 0, -3))


func capture() -> Variant:
	return tied


func restore(state: Variant) -> void:
	tied = (state as Array).filter(func(id: Variant) -> bool: return String(id) in ORDER)
	_show_all()


static func _points(raw: Array, scale: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for at: Array in raw:
		path.append(Vector3(at[0], at[1], at[2]) * scale)
	return path


func _rope(path: Array[Vector3], look: Material) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array(path), THICK * BIG, look, 8)


func _show_all() -> void:
	for i: int in ORDER.size():
		_show(i, 1.0 if ORDER[i] in tied else 0.0, 1.0 if ORDER[i] in tied else 0.0)


## Draws knot `i` with the end this far along, from 0 to 1, and this tight.
func _show(i: int, along: float, tight: float) -> void:
	var knot: Dictionary = _knots[ORDER[i]]
	var loose := _points(knot.line, BIG)
	var drawn := _points(knot.tight, BIG)
	var many := maxi(8, ceili(along * loose.size()))
	var path: Array[Vector3] = []
	for k: int in mini(many, loose.size()):
		path.append(loose[k].lerp(drawn[k], tight))
	_works[i].mesh = _rope(path, _hemp)
	if knot.has("still") and (tight > 0.0 or along == 0.0):
		var still := _points(knot.still, BIG)
		var still_drawn := _points(knot.still_tight, BIG)
		for k: int in still.size():
			still[k] = still[k].lerp(still_drawn[k], tight)
		_stills[i].mesh = _rope(still, _tarred)


func _begin() -> void:
	stage = Stage.CHOOSING
	_eye = _station.view.global_transform
	_marks.show()
	_point()
	set_process(true)


func _finish() -> void:
	set_process(false)
	_marks.hide()
	if stage != Stage.CHOOSING:
		stage = Stage.CHOOSING
		_show(chosen, 1.0 if ORDER[chosen] in tied else 0.0, 1.0 if ORDER[chosen] in tied else 0.0)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3.FORWARD), Vector3(0, 1.62, 1.12) - _station.position)


func _point() -> void:
	_marks.position = cell(chosen)
	_station.say_hint(CHOOSE)
	Captions.say(self, String(_knots[ORDER[chosen]].name) + ". " + USES[ORDER[chosen]], 5.0)


func _pressed(event: InputEvent) -> void:
	if stage == Stage.CHOOSING:
		var by := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		var down := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
		if by != 0 or down != 0:
			chosen = posmod(chosen + by + down * 3, ORDER.size())
			sound("moby_masthead_toggle", cell(chosen), -16.0)
			_point()
		elif event.is_action_pressed(&"fire") and _station.is_held():
			_start()
	elif stage == Stage.ASKING:
		if event.is_action_pressed(&"forward"):
			go(true)
		elif event.is_action_pressed(&"back"):
			go(false)


func _start() -> void:
	step = 0
	_reach = 8.0
	_tight = 0.0
	stage = Stage.RUNNING
	_show(chosen, 0.0, 0.0)
	Captions.hush(self)
	_station.say_hint("Watch the end.")
	sound("moby_masthead_rope", cell(chosen), -8.0)


## Takes the end over or under at the crossing it has come to.
func go(over: bool) -> void:
	if stage != Stage.ASKING:
		return
	var asks: Array = _knots[ORDER[chosen]].asks
	if over != bool(asks[step].over):
		sound("moby_masthead_slip", cell(chosen), -6.0)
		Captions.say(self, FALLS[_slips % FALLS.size()], 3.5)
		_slips += 1
		step = maxi(0, step - 1)
		_reach = 8.0 if step == 0 else float(asks[step].at) - 6.0
		stage = Stage.RUNNING
		return
	step += 1
	stage = Stage.RUNNING
	sound("moby_masthead_rope", cell(chosen), -10.0, randf_range(0.9, 1.2))


func _process(delta: float) -> void:
	var near := cell(chosen) + Vector3(0, -0.03, 0.62)
	var goal := global_transform * Transform3D(Basis.IDENTITY, near if stage != Stage.CHOOSING else Vector3(0, 1.62, 1.12))
	_eye = _eye.interpolate_with(goal, 1.0 - exp(-6.0 * delta))
	_station.aim(_eye)
	var knot: Dictionary = _knots[ORDER[chosen]]
	var asks: Array = knot.asks
	var all := float((knot.line as Array).size())
	match stage:
		Stage.RUNNING:
			var stop := float(asks[step].at) if step < asks.size() else all
			_reach = minf(stop, _reach + delta * PACE)
			_show(chosen, _reach / all, 0.0)
			if _reach >= stop:
				if step < asks.size():
					stage = Stage.ASKING
					_station.say_hint("[W]  Over      [S]  Under")
				else:
					stage = Stage.DRAWING
					_station.say_hint("")
					sound("moby_masthead_tight", cell(chosen), -5.0)
		Stage.DRAWING:
			_tight = minf(1.0, _tight + delta / 0.9)
			_show(chosen, 1.0, smoothstep(0.0, 1.0, _tight))
			if _tight >= 1.0:
				_done()


func _done() -> void:
	stage = Stage.CHOOSING
	var id := ORDER[chosen]
	if not id in tied:
		tied.append(id)
	fact("moby_knot")
	_station.say_hint(CHOOSE)
	Captions.say(self, "Six knots. There is a seventh hook." if tied.size() == ORDER.size() else "A " + String(_knots[id].name).to_lower() + ", and it holds.", 4.0)
