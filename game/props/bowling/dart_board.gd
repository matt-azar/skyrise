class_name DartBoard
extends TableGame
## A dartboard in its cabinet, with chalkboards that keep the score by
## themselves. The back stands against the wall and the throw is along -Z.

enum Phase { IDLE, MENU, AIM, HOLD, FLY, PULL_OUT, OVER }

const MIDDLE := Vector3(0, 1.73, 0.105) # The face of the board.
const EYE := Vector3(0.0, 1.68, 2.3)
const REACH_ASIDE := Vector2(0.4, 0.4) # How far off the middle an aim can go.
const FLIGHT := 0.3
const STEADIES := 0.55
const TIRES := 1.6
const SCATTER := 0.0028
const HOUSE_BEST: Dictionary[String, int] = {"301": 6, "301 double": 6, "clock": 21}
const NAMES: Dictionary[String, String] = {"301": "301", "301 double": "301 double out", "clock": "Clock", "free": "Practice"}
const CHALK := Color("e9e5d6")
const HINT := "[Mouse]  Aim     Hold [Space]  Steady, let go to throw"

var rules := DartRules.new()
var phase := Phase.IDLE
var best: Dictionary = {}

var _darts: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _thrown := 0
var _aim := Vector2.ZERO
var _sway := Vector2.ZERO
var _clock := 0.0
var _life := 0.0
var _held := 0.0
var _from := Transform3D.IDENTITY
var _lands := Vector2.ZERO
var _ring: MeshInstance3D
var _sheet: Label3D
var _records: Label3D
var _lines: Array[String] = []
var _writing := 0.0
var _written := 0
var _turn_points := 0
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	remember()
	_dice.randomize()
	var face := QuadMesh.new()
	face.size = Vector2(0.452, 0.452)
	var print_on := StandardMaterial3D.new()
	print_on.albedo_texture = load("res://game/props/bowling/dart_face.png")
	print_on.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	print_on.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	print_on.roughness = 0.9
	face.material = print_on
	part(face, MIDDLE + Vector3.BACK * 0.0015)
	for i: int in 3:
		var dart := _make_dart("#1d6b6e r0.5")
		_darts.append(dart)
		_homes.append(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.045 + i * 0.045, 1.135, 0.1)))
		dart.transform = _homes[i]
	var old := _make_dart("#5c1a1c r0.8")
	old.transform = _stuck(Vector2(0.0018, -0.0012), Vector2(0.05, 0.03))
	handle("Pull out the old dart", Vector3(0.05, 0.05, 0.16), MIDDLE + Vector3(0, 0, 0.09), _pull_old.bind(old))
	_sheet = _chalk_words(Vector3(-0.86, 2.09, 0.046))
	_records = _chalk_words(Vector3(0.46, 2.09, 0.046))
	_ring = _make_ring()
	open_desk("Throw darts", Vector3(1.8, 1.05, 0.12), Vector3(0, 1.72, 0.08))
	desk.field_of_view = 27.0
	desk.began.connect(_sit_down)
	desk.finished.connect(_walk_away)
	desk.pressed.connect(_on_pressed)
	_show_records()
	_write(["Your throw"], true)
	Blocks.light_from_probes(self)
	set_process(false)


func capture() -> Dictionary:
	return {"best": best.duplicate()}


func restore(state: Dictionary) -> void:
	best = {}
	for kind: String in state.best:
		best[kind] = int(state.best[kind])
	_show_records()


func _sit_down() -> void:
	set_process(true)
	look_from(EYE, MIDDLE + Vector3(0, -0.02, 0), 5.0, true)
	_offer()


func _walk_away() -> void:
	Captions.offer(self, [])
	_ring.hide()
	phase = Phase.IDLE
	for i: int in _darts.size():
		_darts[i].transform = _homes[i]
	_thrown = 0


func _offer() -> void:
	phase = Phase.MENU
	_ring.hide()
	Captions.offer(self, ["301", "301, finish on a double", "Around the clock", "Just throw"])
	desk.say_hint("[1]-[4]  Choose     [Esc]  Leave")


func _on_pressed(event: InputEvent) -> void:
	if phase == Phase.MENU:
		var pick := Captions.picked(event)
		if pick >= 0 and pick < 4:
			start([DartRules.DOWN, DartRules.DOWN_DOUBLE, DartRules.CLOCK, DartRules.FREE][pick])
	elif phase in [Phase.AIM, Phase.HOLD]:
		var moved := TableGame.steady(event) * 0.42
		_aim = (_aim + Vector2(moved.x, -moved.y)).clamp(-REACH_ASIDE, REACH_ASIDE)
		if phase == Phase.HOLD and event.is_action_pressed(&"extra"):
			phase = Phase.AIM
			disarm()


func start(kind: String) -> void:
	Captions.offer(self, [])
	rules = DartRules.new(kind)
	_write([NAMES[kind]], true)
	_begin_turn()


func _begin_turn() -> void:
	var clock := rules.game == DartRules.CLOCK
	desk.say_hint(("Throw at %s.     " % ("the bull" if rules.target == 21 else str(rules.target)) if clock else "") + HINT)
	for i: int in _darts.size():
		_darts[i].transform = _homes[i]
	_thrown = 0
	_turn_points = 0
	rules.begin_turn()
	if rules.game == DartRules.CLOCK:
		_write(["Now " + _target_name()])
	_take_dart()


func _take_dart() -> void:
	phase = Phase.AIM
	disarm()
	_clock = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_life += delta
	_write_on(delta)
	match phase:
		Phase.IDLE:
			if _written >= _sheet.text.length():
				set_process(false)
		Phase.AIM, Phase.HOLD:
			_take_aim(delta)
		Phase.FLY:
			_fly()
		Phase.PULL_OUT:
			if _clock > 0.5 and is_firing():
				sound("bowling_dart_pull", MIDDLE, -2.0)
				if rules.done:
					_offer()
				else:
					_begin_turn()
	move_camera(delta)


## A hand is never still. Holding steadies it for a moment, and then it tires.
func _take_aim(delta: float) -> void:
	var stick := desk.stick()
	_aim = (_aim + Vector2(stick.x, -stick.y) * 0.12 * delta).clamp(-REACH_ASIDE, REACH_ASIDE)
	if phase == Phase.AIM and is_firing():
		phase = Phase.HOLD
		_held = 0.0
	var loose := 0.013
	if phase == Phase.HOLD:
		_held += delta
		loose = lerpf(0.013, 0.0035, smoothstep(0.0, STEADIES, _held)) + 0.016 * smoothstep(TIRES, TIRES + 2.0, _held)
	_sway = Vector2(sin(_life * 1.7) + 0.5 * sin(_life * 3.1 + 1.0), cos(_life * 1.3) + 0.5 * sin(_life * 4.3)) * loose
	var point := _aim + _sway
	_ring.show()
	_ring.position = MIDDLE + Vector3(point.x, point.y, 0.004)
	var drawn := smoothstep(0.0, STEADIES, _held) if phase == Phase.HOLD else 0.0
	_from = _in_hand(point, drawn)
	_darts[_thrown].transform = _darts[_thrown].transform.interpolate_with(_from, 1.0 - exp(-14.0 * delta))
	if phase == Phase.HOLD and not is_firing():
		if _held < 0.08:
			phase = Phase.AIM
			return
		_lands = point + Vector2(_dice.randfn(0.0, SCATTER), _dice.randfn(0.0, SCATTER))
		_from = _darts[_thrown].transform
		_ring.hide()
		phase = Phase.FLY
		_clock = 0.0


func _in_hand(point: Vector2, drawn: float) -> Transform3D:
	var at := EYE + Vector3(0.095 + point.x * 0.1, -0.078 + point.y * 0.1, -0.5 + 0.09 * drawn)
	return Transform3D(Basis.looking_at(MIDDLE + Vector3(point.x, point.y + 0.06, 0) - at, Vector3.UP), at)


func _fly() -> void:
	var along := clampf(_clock / FLIGHT, 0.0, 1.0)
	var goal := MIDDLE + Vector3(_lands.x, _lands.y, 0)
	var dart := _darts[_thrown]
	var arc := func(t: float) -> Vector3:
		return _from.origin.lerp(goal, t) + Vector3.UP * 0.16 * t * (1.0 - t)
	var at: Vector3 = arc.call(along)
	if along < 1.0:
		var ahead: Vector3 = arc.call(minf(along + 0.02, 1.02))
		dart.transform = Transform3D(Basis.looking_at(ahead - at, Vector3.UP) * Basis(Vector3.BACK, along * 5.0), at)
		return
	dart.transform = _stuck(_lands, Vector2(_dice.randf_range(-0.02, 0.09), _dice.randf_range(-0.05, 0.05)))
	_quiver(dart)
	sound("bowling_dart", goal)
	_score()


func _score() -> void:
	var bed := DartRules.bed_at(_lands)
	var result := rules.throw(bed)
	_turn_points += bed.points()
	_thrown += 1
	Captions.say(self, bed.words() + _standing(), 1.8)
	if rules.game == DartRules.CLOCK:
		if result.hit and not rules.done:
			_write([_target_name()])
	elif rules.game != DartRules.FREE:
		if result.bust:
			Captions.say(self, "Bust. Back to %d." % rules.left, 2.0)
			_write(["bust   %d" % rules.left])
			_end_turn()
			return
		if _thrown == 3 or rules.done:
			_write(["%d   %d" % [_turn_points, rules.left]])
	elif _thrown == 3:
		_write([str(_turn_points)])
	if rules.done:
		_win()
	if _thrown == 3 or rules.done:
		_end_turn()
	else:
		_take_dart()


## What is still to do, after the words for a dart.
func _standing() -> String:
	match rules.game:
		DartRules.CLOCK:
			return "" if rules.done else ". Next is the bull." if rules.target == 21 else ". Next is %d." % rules.target
		DartRules.FREE:
			return ". %d so far." % _turn_points
	return ". %d left." % rules.left


func _end_turn() -> void:
	phase = Phase.PULL_OUT
	_clock = 0.0
	disarm()
	desk.say_hint("[Space]  Pull out the darts")


func _win() -> void:
	var record := int(best.get(rules.game, 0))
	var better := record == 0 or rules.darts < record
	if better:
		best[rules.game] = rules.darts
	_write(["%d darts" % rules.darts])
	_show_records()
	Captions.say(self, "Done in %d darts.%s" % [rules.darts, " Your best." if better else ""], 4.0)
	fact("bowling.darts_finished")


func _target_name() -> String:
	return "Bull" if rules.target == 21 else str(rules.target)


# The chalkboards

## Adds lines to the sheet, which appear a letter at a time.
func _write(lines: Array[String], fresh := false) -> void:
	if fresh:
		_lines.clear()
		_written = 0
	_lines.append_array(lines)
	while _lines.size() > 8:
		_written = maxi(_written - _lines[1].length() - 1, 0)
		_lines.remove_at(1) # The name of the game stays on top.
	_sheet.text = "\n".join(_lines)
	_sheet.set_meta(&"whole", _sheet.text)
	_sheet.text = _sheet.text.left(_written)
	if is_inside_tree() and desk.in_use():
		sound("bowling_chalkboard", _sheet.position, -4.0)
	else:
		_written = String(_sheet.get_meta(&"whole")).length()
		_sheet.text = _sheet.get_meta(&"whole")


func _write_on(delta: float) -> void:
	var whole: String = _sheet.get_meta(&"whole", "")
	if _written >= whole.length():
		return
	_writing += delta
	if _writing > 0.09:
		_writing = 0.0
		_written += 1
		_sheet.text = whole.left(_written)


func _show_records() -> void:
	var lines := PackedStringArray(["Fewest darts"])
	for kind: String in HOUSE_BEST:
		lines.append("\n%s\nyou %s     HOUSE %d" % [NAMES[kind], str(best[kind]) if best.has(kind) else "-", HOUSE_BEST[kind]])
	_records.text = "\n".join(lines)


func _chalk_words(at: Vector3) -> Label3D:
	var label := words("", 0.066, at, CHALK, "hand")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.line_spacing = -26.0
	label.modulate.a = 0.88
	return label


# Darts

func _pull_old(_player: Player, old: Node3D) -> void:
	sound("bowling_dart_pull", MIDDLE, -8.0, 0.7)
	_quiver(old)
	Captions.say(self, "It is stuck fast.")


func _quiver(dart: Node3D) -> void:
	var rest := dart.basis
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		dart.basis = Basis(Vector3.RIGHT, sin(t * 60.0) * 0.05 * (1.0 - t)) * rest, 0.0, 1.0, 0.45)


## Sticking in the board, with its tail a little up and to one side.
func _stuck(at: Vector2, tilt: Vector2) -> Transform3D:
	var turn := Basis.from_euler(Vector3(-tilt.x, tilt.y, 0))
	return Transform3D(turn, MIDDLE + Vector3(at.x, at.y, 0) - turn.z * 0.009)


## A dart with its point at the origin and its tail along +Z.
func _make_dart(flights: String) -> Node3D:
	var dart := pivot(Vector3.ZERO)
	var body := pivot(Vector3.ZERO, dart)
	body.rotation.x = PI / 2.0
	lathe([Vector2(0, 0), Vector2(0.0011, 0.012), Vector2(0.0011, 0.03)], Vector3.ZERO, "#9a9ea2 r0.25 m1", body)
	lathe([Vector2(0.0011, 0.028), Vector2(0.0032, 0.036), Vector2(0.0036, 0.05), Vector2(0.0033, 0.052), Vector2(0.0037, 0.055), Vector2(0.0033, 0.058), Vector2(0.0037, 0.061),
			Vector2(0.0033, 0.064), Vector2(0.0036, 0.067), Vector2(0.0026, 0.08)], Vector3.ZERO, "#b08a3c r0.28 m1", body)
	cylinder(0.0019, 0.05, Vector3(0, 0.103, 0), "#23211f r0.6", body)
	for i: int in 2:
		var fin := box(Vector3(0.036, 0.034, 0.0006), Vector3(0, 0.137, 0), flights, body)
		fin.rotation.y = PI / 4.0 + PI / 2.0 * i
	return dart


func _make_ring() -> MeshInstance3D:
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.0052
	hoop.outer_radius = 0.0066
	hoop.rings = 24
	hoop.ring_segments = 4
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("fff3d8")
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hoop.material = pale
	var ring := part(hoop, Vector3.ZERO)
	ring.rotation.x = PI / 2.0
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.hide()
	return ring
