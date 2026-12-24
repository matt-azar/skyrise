class_name MobyHoldScrimshaw
extends Prop
## The scrimshaw bench: a whale's tooth held in a cup, to scratch with a needle, rub with
## lampblack, wipe, polish and keep on the shelf above. The bench itself is in the data.
##
## The needle follows the hand, by mouse or keys, and the tooth rolls to keep it in view,
## so a picture can run all the way around. A pattern pricked through paper can be followed.

enum { NEEDLE, BLACK, RAG, POLISH }

const TOP := 0.76 ## The bench's top.
const TOOTH := Vector3(-0.09, TOP + 0.125, 0.06)
const EYE := Vector3(0.0, TOP + 0.235, 0.33)
const LOOK := Vector3(0.0, TOP + 0.125, 0.06)
const FIELD := 38.0
const PATTERNS := "res://data/moby_dick/hold_patterns.json"
const KEPT := 8
const SHELF := Vector3(-0.63, 1.405, -0.19)
const SHELF_STEP := 0.18
const SLOW := 0.045 ## Meters a second, with the keys.
const LEAN := deg_to_rad(38) ## The tooth rolls when the needle gets this far around.
const HINTS: Array[String] = [
	"[Mouse] or [W A S D]  Move   [Click] or [Space]  Scratch   [P]  Pattern   [2]  Lampblack",
	"[Click] or [Space]  Rub lampblack into the lines   [3]  Rag   [1]  Needle",
	"[Click] or [Space]  Wipe   [4]  Polish   [1]  Needle",
	"[Click] or [Space]  Polish with whale oil   [K]  Keep it on the shelf   [1]  Needle",
]

var tool := NEEDLE
var pattern := 0 ## 0 is none.
var kept: Array[Dictionary] = []
var tooth: MobyHoldTooth
var at := Vector2(0.52, 0.45) ## Where the needle is, as places on MobyHoldTooth.

var _station: PropStation
var _roll: Node3D
var _tools: Array[Node3D] = []
var _resting: Array[Node3D] = []
var _light: OmniLight3D
var _scratch: AudioStreamPlayer3D
var _rub: AudioStreamPlayer3D
var _speed := 0.0
var _pressing := false
var _mouse_free := false
var _moved := Vector2.ZERO
var _shelf: Array[Node3D] = []
var _taken := -1
var _lines: Array[PackedVector2Array] = []
var _keeping := false

static var _patterns: Array = []
static var _pricks: Dictionary[int, ImageTexture] = {}


func _ready() -> void:
	remember()
	_roll = pivot(TOOTH)
	tooth = MobyHoldTooth.new()
	_roll.add_child(tooth)
	_make_tools()
	_station = station("Work at scrimshaw", HINTS[0], Vector3(0.7, 0.4, 0.45), Vector3(0, TOP + 0.13, 0.02), EYE, LOOK)
	_station.field_of_view = FIELD
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_light = lamp(Vector3(-0.32, TOP + 0.42, 0.22), Color("ffcf98"), 0.0, 1.3)
	_light.visible = false
	_scratch = loop("loop_moby_hold_scratch", TOOTH, -60.0, 5.0)
	_rub = loop("loop_moby_hold_rub", TOOTH, -60.0, 5.0)
	for i: int in KEPT:
		_shelf.append(pivot(SHELF + Vector3(i * SHELF_STEP, 0, 0)))
		var take := handle("Take it down", Vector3(0.14, 0.24, 0.16), Vector3(0, 0.1, 0.02), _take_down.bind(i), _shelf[i])
		take.name = "Take"
		MobyHoldKit.allow(take, false)
	set_process(false)
	_choose(NEEDLE)


# The things on the bench

func _make_tools() -> void:
	var needle := func(kit: MobyHoldKit) -> void: # Points along -Y from its tip at the origin.
		kit.rod([Vector3(0, 0, 0), Vector3(0, 0.012, 0)], 0.0006, "steel", 6)
		kit.turned([Vector2(0.0006, 0.012), Vector2(0.0013, 0.03), Vector2(0.0013, 0.045)], Vector3.ZERO, "steel", Vector3.UP, 8)
		kit.turned([Vector2(0.0015, 0.043), Vector2(0.0042, 0.046), Vector2(0.0048, 0.054), Vector2(0.0036, 0.06), Vector2(0.0052, 0.085), Vector2(0.0058, 0.11), Vector2(0.004, 0.13), Vector2(0.0056, 0.137), Vector2(0.0, 0.145)], Vector3.ZERO, "bone", Vector3.UP, 12)
	var dauber := func(kit: MobyHoldKit) -> void:
		kit.ball(Vector3(0.021, 0.016, 0.021), Vector3(0, 0.006, 0), "ink", 12)
		kit.ball(Vector3(0.017, 0.014, 0.017), Vector3(0, 0.014, 0), "canvas", 10)
		kit.turned([Vector2(0.005, 0.015), Vector2(0.004, 0.05), Vector2(0.006, 0.09), Vector2(0, 0.095)], Vector3.ZERO, "oak", Vector3.UP, 8)
	var rag := func(kit: MobyHoldKit) -> void:
		for i: int in 5:
			kit.ball(Vector3(0.034 - i * 0.002, 0.014, 0.026), Vector3(sin(i * 2.1) * 0.012, 0.007 + i * 0.004, cos(i * 1.7) * 0.01), "linen", 9)
		kit.ball(Vector3(0.03, 0.006, 0.02), Vector3(0.004, 0.002, 0), "blanket", 8)
	var pad := func(kit: MobyHoldKit) -> void:
		kit.box(Vector3(0.036, 0.014, 0.028), Vector3(0, 0.008, 0), "leather", 0.006)
		kit.box(Vector3(0.03, 0.012, 0.022), Vector3(0, 0.02, 0), "wool", 0.005)
	var makers: Array[Callable] = [needle, dauber, rag, pad]
	var rests: Array[Transform3D] = [
		Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0.4)), Vector3(0.2, TOP + 0.006, 0.1)),
		Transform3D(Basis.from_euler(Vector3(0.25, 0, -0.3)), Vector3(0.272, TOP + 0.045, -0.035)),
		Transform3D(Basis.IDENTITY, Vector3(0.36, TOP, 0.09)), Transform3D(Basis.from_euler(Vector3(0, 0.5, 0)), Vector3(0.45, TOP, 0.0)),
	]
	for i: int in 4:
		var made := MobyHoldKit.shared("scrimshaw tool %d" % i, makers[i])
		var held := MobyHoldKit.show(made)
		held.visible = false
		add_child(held)
		_tools.append(held)
		var rest := MobyHoldKit.show(made, SMALL_REACH)
		rest.transform = rests[i]
		add_child(rest)
		_resting.append(rest)


func _choose(new_tool: int) -> void:
	tooth.end_stroke()
	tool = new_tool
	for i: int in 4:
		_resting[i].visible = not (_station.in_use() and i == tool)
		_tools[i].visible = _station.in_use() and i == tool
	if _station.in_use():
		sound("moby_hold_tool", TOOTH, -14.0, 1.0 + tool * 0.08)
		_station.say_hint(HINTS[tool])


func _choose_pattern(which: int) -> void:
	pattern = which
	_lines.clear()
	if pattern == 0:
		tooth.show_pricks(null)
		return
	for line: Array in all_patterns()[pattern - 1].lines:
		var placed := PackedVector2Array()
		for point: Array in line:
			placed.append(pattern_place(Vector2(float(point[0]), float(point[1]))))
		_lines.append(placed)
	tooth.show_pricks(_pricks_of(pattern))


static func all_patterns() -> Array:
	if _patterns.is_empty():
		_patterns = JSON.parse_string(FileAccess.get_file_as_string(PATTERNS))
	return _patterns


## Where a point of a pattern, 1.6 wide and 1 high, falls on the tooth.
static func pattern_place(point: Vector2) -> Vector2:
	return Vector2(0.522 + (point.y - 0.5) * 0.35, 0.15 + point.x * 0.4)


func _pricks_of(which: int) -> ImageTexture:
	if not _pricks.has(which):
		var picture := Image.create_empty(1024, 1024, false, Image.FORMAT_L8)
		for line: PackedVector2Array in _lines:
			var left := 0.0
			for i: int in range(1, line.size()):
				var long := (line[i] - line[i - 1]).length()
				while left <= long:
					var dot := line[i - 1].lerp(line[i], left / maxf(long, 0.00001)) * 1024.0
					for y: int in range(-1, 2):
						for x: int in range(-1, 2):
							picture.set_pixelv((Vector2i(dot) + Vector2i(x, y)).clampi(0, 1023), Color.WHITE if x == 0 or y == 0 else Color.GRAY)
					left += 0.0075
				left -= long
		_pricks[which] = ImageTexture.create_from_image(picture)
	return _pricks[which]


# Working

func _begin() -> void:
	_mouse_free = false
	_moved = Vector2.ZERO
	_light.visible = true
	create_tween().tween_property(_light, "light_energy", 0.9, 0.5)
	_scratch.play()
	_rub.play()
	_choose(tool)
	set_process(true)


func _finish() -> void:
	tooth.end_stroke()
	_pressing = false
	_scratch.stop()
	_rub.stop()
	_light.visible = false
	_light.light_energy = 0.0
	set_process(false)
	for i: int in 4:
		_tools[i].visible = false
		_resting[i].visible = true


func _on_pressed(event: InputEvent) -> void:
	if _keeping:
		return
	if event is InputEventMouseMotion:
		_moved += (event as InputEventMouseMotion).screen_relative
		return
	if event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			roll_by(0.16 if button == MOUSE_BUTTON_WHEEL_UP else -0.16)
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).physical_keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				_choose((event as InputEventKey).physical_keycode - KEY_1)
			KEY_P:
				_choose_pattern((pattern + 1) % (all_patterns().size() + 1))
				sound("moby_hold_paper", TOOTH, -12.0)
				Captions.say(self, "No pattern." if pattern == 0 else String(all_patterns()[pattern - 1].name) + ".", 2.0)
			KEY_K:
				keep()
			KEY_X:
				tooth.clean()
				_choose_pattern(pattern)
				sound("moby_hold_scrape", TOOTH, -8.0)
				Captions.say(self, "Scraped back to clean bone.", 2.5)
	elif event is InputEventJoypadButton and event.is_pressed():
		if event.is_action_pressed(&"extra"):
			_choose((tool + 1) % 4)
		elif (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
			keep()


## Rolls the tooth in its cup, with the needle staying where it is.
func roll_by(angle: float) -> void:
	_roll.rotation.x += angle
	at.x = fposmod(at.x + angle / TAU, 1.0)
	tooth.end_stroke()
	_pressing = false


func _process(delta: float) -> void:
	if _keeping:
		return
	var click := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not click:
		_mouse_free = true
	var pressed := (click and _mouse_free) or _station.is_held()
	# One dot of the screen is one dot of the picture, so the needle keeps up with the hand.
	var scale_now := 2.0 * tan(deg_to_rad(FIELD) / 2.0) * 0.265 / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var hand := Vector2(_moved.x, -_moved.y) * scale_now * Settings.mouse_sensitivity
	_moved = Vector2.ZERO
	var stick := _station.stick()
	hand += Vector2(stick.x, -stick.y) * SLOW * (0.4 if Input.is_action_pressed(&"sprint") else 1.0) * delta
	move(hand, pressed, delta)


## Moves the needle this many meters across and up, pressing or not.
func move(hand: Vector2, pressed: bool, delta: float) -> void:
	var far := hand.length()
	_speed = lerpf(_speed, far / maxf(delta, 0.001), 1.0 - exp(-14.0 * delta))
	# Long moves go in small steps, or the line would cut corners.
	var steps := clampi(ceili(far / 0.0012), 1, 60)
	for i: int in steps:
		at.y = clampf(at.y + hand.x / steps / MobyHoldTooth.LONG, 0.13, 0.975)
		at.x = fposmod(at.x + hand.y / steps / MobyHoldTooth.girth(at.y), 1.0)
		if pressed and tool == NEEDLE:
			_pull_to_pricks()
		_work(pressed, delta, far / steps)
	_pressing = pressed
	if not pressed:
		tooth.end_stroke()
	tooth.refresh()
	var lean := wrapf(TAU * (at.x - 0.5) - _roll.rotation.x, -PI, PI)
	if absf(lean) > LEAN:
		_roll.rotation.x += (lean - signf(lean) * LEAN) * (1.0 - exp(-9.0 * delta))
	_place_tool(pressed)
	var loud := clampf(_speed / 0.05, 0.0, 1.0) if pressed else 0.0
	_scratch.volume_db = linear_to_db(maxf(loud * 0.5, 0.0001)) if tool == NEEDLE else -80.0
	_scratch.pitch_scale = 0.85 + 0.5 * loud
	_rub.volume_db = linear_to_db(maxf(loud * 0.5, 0.0001)) if tool != NEEDLE else -80.0
	_rub.pitch_scale = 0.8 + 0.12 * tool + 0.2 * loud


func _work(pressed: bool, delta: float, far: float) -> void:
	if not pressed:
		return
	match tool:
		NEEDLE:
			if not _pressing:
				tooth.begin_stroke(at, clampf(1.35 - _speed * 5.0, 0.75, 1.35))
				_pressing = true
			else:
				tooth.extend_stroke(at)
		BLACK:
			tooth.blacken(at, 0.03 + far * 180.0 + delta)
		RAG:
			tooth.wipe(at, 0.01 + far * 90.0 + delta * 0.5)
		POLISH:
			tooth.polish(at, far * 45.0 + delta * 0.2)


## The needle's point drops from prick to prick, a little.
func _pull_to_pricks() -> void:
	var best := 0.007
	var goal := at
	for line: PackedVector2Array in _lines:
		for i: int in range(1, line.size()):
			var near := Geometry2D.get_closest_point_to_segment(at, line[i - 1], line[i])
			if near.distance_to(at) < best:
				best = near.distance_to(at)
				goal = near
	at = at.lerp(goal, 0.3)


func _place_tool(pressed: bool) -> void:
	var point := to_local(tooth.to_global(MobyHoldTooth.surface(at)))
	var out := (global_basis.inverse() * tooth.global_basis * MobyHoldTooth.normal(at)).normalized()
	var held := _tools[tool]
	if tool == NEEDLE:
		var lean := (out + Vector3(0.75, 0.55, 0.25)).normalized()
		held.transform = Transform3D(Basis(Quaternion(Vector3.UP, lean)), point + out * (0.0 if pressed else 0.0035))
	else:
		var wobble := sin(Time.get_ticks_msec() * 0.02) * 0.12 * clampf(_speed * 12.0, 0.0, 1.0) if pressed else 0.0
		held.transform = Transform3D(Basis(Quaternion(Vector3.UP, (out + Vector3(0.12, 0.15 + wobble, 0)).normalized())), point + out * (0.0 if pressed else 0.006))


# Keeping

func keep() -> void:
	if _keeping:
		return
	if tooth.strokes.is_empty():
		Captions.say(self, "There is nothing on it yet. The whale left room.", 3.0)
		return
	if not tooth.is_inked():
		Captions.say(self, "The lines hardly show. Rub in some lampblack.", 3.0)
		return
	if tooth.smeared() > 0.25:
		Captions.say(self, "Wipe it first, or the whole ship will wear it.", 3.0)
		return
	_keeping = true
	Pequod.enter(self, "scrimshaw")
	var state := tooth.capture()
	if kept.size() >= KEPT:
		kept.pop_front()
		_show_shelf()
		Captions.say(self, "The shelf is full. The oldest has gone home in somebody's sock.", 3.5)
	var place := kept.size()
	var up := create_tween()
	up.tween_property(_roll, "position", TOOTH + Vector3(0, 0.05, 0.08), 0.35).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(_roll, "rotation", Vector3(0, 0, 0), 0.35)
	up.tween_interval(0.5)
	up.tween_property(_roll, "position", _shelf[place].position + Vector3(0, 0.02, 0), 0.7).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(_roll, "rotation", Vector3(0, 0, PI / 2.0), 0.7)
	await up.finished
	sound("moby_hold_tooth_set", _shelf[place].position, -6.0)
	kept.append(state)
	_show_shelf()
	tooth.clean()
	_choose_pattern(0)
	_roll.position = TOOTH + Vector3(-0.35, 0, 0)
	_roll.rotation = Vector3.ZERO
	at = Vector2(0.52, 0.45)
	_choose(NEEDLE)
	var back := create_tween()
	back.tween_property(_roll, "position", TOOTH, 0.5).set_trans(Tween.TRANS_SINE)
	await back.finished
	_keeping = false


func _show_shelf() -> void:
	for i: int in KEPT:
		var old := _shelf[i].get_node_or_null(^"Kept")
		var take := _shelf[i].get_node(^"Take") as Interactable
		if old != null:
			_shelf[i].remove_child(old)
			old.free()
		MobyHoldKit.allow(take, i < kept.size())
		take.prompt = "Take it down"
		if i < kept.size() and i != _taken:
			var made := _copy(i)
			made.name = "Kept"
			made.rotation = Vector3(0, 0, PI / 2.0)
			made.position = Vector3(0.0, 0.004, 0.0)
			_shelf[i].add_child(made)


func _copy(which: int) -> MobyHoldTooth:
	var made := MobyHoldTooth.new(512)
	made.restore(kept[which])
	made.settle()
	return made


## Kept teeth can be carried around the ship and put back.
func _take_down(player: Player, which: int) -> void:
	if _taken == which:
		if Hands.has(self, "moby_scrimshaw"):
			Hands.of(player).discard()
		_taken = -1
		_show_shelf()
		sound("moby_hold_tooth_set", _shelf[which].position, -8.0)
		return
	if _taken >= 0:
		_taken = -1
	_taken = which
	_show_shelf()
	(_shelf[which].get_node(^"Take") as Interactable).prompt = "Put it back"
	var held := Held.new(&"moby_scrimshaw", "Scrimshaw", Vector3(0.18, 0.07, 0.06))
	var turn := Node3D.new()
	var copy := _copy(which)
	copy.position = Vector3(-0.085, 0.034, 0)
	turn.add_child(copy)
	held.add_child(turn)
	held.verb = "Turn it over"
	held.on_use = func(_by: Player) -> void:
		held.create_tween().tween_property(copy, "rotation:x", snappedf(copy.rotation.x + PI / 2.0, PI / 2.0), 0.6).set_trans(Tween.TRANS_SINE)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.12)), Vector3(0.06, -0.13, -0.27))
	Hands.of(player).take(held)
	sound("moby_hold_tool", _shelf[which].position, -10.0)


func capture() -> Dictionary:
	return {"tooth": tooth.capture(), "kept": kept, "pattern": pattern}


func restore(state: Dictionary) -> void:
	tooth.restore(state.get("tooth", {}) as Dictionary)
	kept.clear()
	for one: Variant in state.get("kept", []) as Array:
		kept.append(one as Dictionary)
	_choose_pattern(clampi(int(state.get("pattern", 0)), 0, all_patterns().size()))
	_show_shelf()
