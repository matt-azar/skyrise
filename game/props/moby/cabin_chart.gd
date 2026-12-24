class_name MobyCabinChart
extends Prop
## Ahab's screwed-down table with his chart on it (chapter 44). The player pricks
## the white whale's sightings from old log-books, turns the months until they
## gather, rules two lines with the parallel rulers, and sets the dividers where
## they cross: the Season-on-the-Line. Nothing can go wrong. A wrong move is
## only answered dryly.

enum { PRICK, MONTHS, RULE, CROSS, WALK, DONE }

const TOP := 0.79 ## Of the chart, above the ground.
const SIZE := Vector2(1.72, 0.931)
const NEAR := 34.0 ## Pixels on the sheet that count as the right place.
const WHERE := "[Mouse] or [W A S D]  Move      [Space]  "

var stage := PRICK
var sheet: MobyCabinChartSheet

var _data: Dictionary
var _station: PropStation
var _view: SubViewport
var _paper: ShaderMaterial
var _dividers: Node3D
var _leg: Node3D
var _ruler: Node3D
var _at := MobyCabinChartSheet.PIXELS / 2.0
var _turn := 0.35 ## Of the ruler, in radians, counted down to the right.
var _ruled: Array[String] = []
var _walk: Tween
var _swing := 0.0


func _ready() -> void:
	remember()
	_data = Building.read_json("res://data/moby_dick/cabin_chart.json")
	_make_sheet()
	_make_tools()
	_station = station("Study the chart", "", Vector3(1.75, 0.1, 0.98), Vector3(0, TOP + 0.03, 0), Vector3(0, TOP + 0.95, 0.02), Vector3(0, TOP, 0))
	_station.wants_mouse = true
	_station.field_of_view = 56.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	set_process(false)
	_show()


func _make_sheet() -> void:
	sheet = MobyCabinChartSheet.new()
	sheet.sightings = _data.sightings
	sheet.months = _data.months
	sheet.size = MobyCabinChartSheet.PIXELS
	for stop: Array in _data.passage:
		sheet.passage.append(MobyCabinChartSheet.at(stop[0], stop[1]))
	_view = SubViewport.new()
	_view.size = Vector2i(MobyCabinChartSheet.PIXELS)
	_view.disable_3d = true
	_view.transparent_bg = true
	add_child(_view)
	_view.add_child(sheet)
	_paper = ShaderMaterial.new()
	_paper.shader = load("res://game/props/moby/cabin_chart.gdshader")
	_paper.set_shader_parameter(&"printed", load("res://art/textures/moby_cabin/chart.jpg"))
	_paper.set_shader_parameter(&"wrinkles", load("res://art/textures/moby_cabin/chart_wrinkles.png"))
	_paper.set_shader_parameter(&"drawn", _view.get_texture())
	part(_curled(), Vector3(0, TOP, 0)).name = "Chart"


## A sheet that has been rolled for years and would like to be again.
func _curled() -> ArrayMesh:
	const ACROSS := 56
	const DOWN := 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paper)
	for row: int in DOWN + 1:
		for i: int in ACROSS + 1:
			var u := float(i) / ACROSS
			var v := float(row) / DOWN
			var out := maxf(absf(u - 0.5) * 2.0 - 0.93, 0.0) / 0.07
			var rise := out * out * 0.03 + 0.0025 * sin(u * 19.0) * sin(v * 5.0) + 0.003
			tool.set_uv(Vector2(u, v))
			tool.add_vertex(Vector3((u - 0.5) * SIZE.x - signf(u - 0.5) * out * out * 0.012, rise, (v - 0.5) * SIZE.y))
	for row: int in DOWN:
		for i: int in ACROSS:
			var a := row * (ACROSS + 1) + i
			var b := a + ACROSS + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


func _make_tools() -> void:
	const BRASS := "#a8874a r0.35 m0.9"
	_dividers = pivot(Vector3(0.62, TOP + 0.012, 0.36))
	for side: float in [-1.0, 1.0]:
		var one := pivot(Vector3(0, 0.15, 0), _dividers)
		one.rotation.z = side * 0.16
		part(HotelParts.shared("moby_divider", func() -> Array: return [
			HotelParts.lathe([Vector2(0, -0.152), Vector2(0.0016, -0.13), Vector2(0.0022, -0.075)], 0, 0, 0, "#8d9196 r0.3 m0.9"),
			HotelParts.lathe([Vector2(0.0035, -0.078), Vector2(0.0042, -0.07), Vector2(0.0036, -0.03), Vector2(0.006, 0.0), Vector2(0.004, 0.012)], 0, 0, 0, BRASS)]), Vector3.ZERO, one)
		if side > 0.0:
			_leg = one
	cylinder(0.009, 0.012, Vector3(0, 0.153, 0), BRASS, _dividers).rotation.x = PI / 2.0
	_ruler = pivot(Vector3(-0.5, TOP + 0.012, 0.4))
	part(HotelParts.shared("moby_ruler", func() -> Array:
		var parts: Array = []
		for side: float in [-1.0, 1.0]:
			parts.append(HotelParts.box(0.62, 0.007, 0.03, 0, 0, side * 0.021, "#241812 r0.4", 0.002))
			for end: float in [-0.19, 0.19]:
				parts.append(HotelParts.cylinder(0.011, 0.004, end + side * 0.012, 0.007, side * 0.021, BRASS))
		for end: float in [-0.19, 0.19]:
			parts.append(HotelParts.turned(HotelParts.box(0.055, 0.002, 0.008, end, 0.0095, 0, BRASS), Vector3(0, -60, 0)))
		return parts), Vector3.ZERO, _ruler)
	_put_down_tools()


func _put_down_tools() -> void:
	_dividers.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.5, 0)), Vector3(0.6, TOP + 0.014, 0.42))
	_ruler.transform = Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.12, TOP + 0.012, 0.425))


func capture() -> Dictionary:
	return {"stage": DONE if stage == WALK else stage, "pricked": sheet.pricked, "ruled": _ruled.duplicate()}


func restore(state: Dictionary) -> void:
	stage = clampi(int(state.get("stage", PRICK)), PRICK, DONE)
	sheet.pricked = clampi(int(state.get("pricked", 0)), 0, sheet.sightings.size())
	_ruled.clear()
	sheet.lines.clear()
	sheet.month = 6 if stage == MONTHS else 0
	for kind: String in state.get("ruled", []):
		_add_line(kind)
	sheet.crossing = crossing() if stage == DONE else Vector2(-1, -1)
	sheet.walked = 1.0 if stage == DONE else 0.0
	_show()


func _process(delta: float) -> void:
	# The lamp over the table keeps the same time.
	_swing = MobyCabinLamp.lean(self) * 14.0
	_paper.set_shader_parameter(&"swing", _swing)
	if not _station.in_use() or stage in [WALK, DONE]:
		return
	var stick := _station.stick()
	if stick == Vector2.ZERO:
		return
	if stage == RULE:
		_turn = wrapf(_turn + stick.x * delta * 0.7, -PI / 2.0, PI / 2.0)
		_at.y += stick.y * delta * 170.0
	elif stage != MONTHS:
		_at += stick * delta * (110.0 if Input.is_action_pressed(&"crouch") else 330.0)
	_at = _at.clamp(Vector2.ONE * 50.0, MobyCabinChartSheet.PIXELS - Vector2.ONE * 50.0)
	_show()


func _begin() -> void:
	set_process(true)
	sound("page", Vector3(0, TOP, 0), -12.0, 0.9)
	_show()


func _finish() -> void:
	set_process(false)
	if stage == WALK:
		_arrive()
	_put_down_tools()
	sheet.cursor = Vector2(-1, -1)
	sheet.month = 0
	_draw_again()


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion and stage not in [MONTHS, WALK, DONE]:
		_at = _under((event as InputEventMouseMotion).position)
		_show()
		return
	if stage == MONTHS and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		_turn_month(1 if event.is_action_pressed(&"right") else -1)
	elif stage == RULE and event is InputEventMouseButton and event.is_pressed() \
			and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_turn += 0.05 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.05
		sound("moby_cabin_ruler", Vector3(0, TOP, 0), -20.0, 1.2)
		_show()
	elif event.is_action_pressed(&"fire") or (event is InputEventMouseButton and event.is_pressed()
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		if event is InputEventMouseButton and stage not in [MONTHS, WALK, DONE]:
			_at = _under((event as InputEventMouseButton).position)
		act()


## The point of the sheet under a point of the window.
func _under(at: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(global_basis.y.normalized(), to_global(Vector3(0, TOP, 0))).intersects_ray(
			camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return _at
	var local := to_local(hit as Vector3)
	return (Vector2(local.x / SIZE.x + 0.5, local.z / SIZE.y + 0.5) * MobyCabinChartSheet.PIXELS) \
			.clamp(Vector2.ONE * 50.0, MobyCabinChartSheet.PIXELS - Vector2.ONE * 50.0)


func _on_table(at: Vector2) -> Vector3:
	return Vector3((at.x / MobyCabinChartSheet.PIXELS.x - 0.5) * SIZE.x, TOP + 0.006, (at.y / MobyCabinChartSheet.PIXELS.y - 0.5) * SIZE.y)


## Moves the tool in hand, such as in tests.
func point_at(at: Vector2, turn := _turn) -> void:
	_at = at
	_turn = turn
	_show()


func act() -> void:
	match stage:
		PRICK:
			_prick()
		MONTHS:
			_keep_month()
		RULE:
			_rule()
		CROSS:
			_set_dividers()
		DONE:
			_rub_out()


func _prick() -> void:
	var wanted := sheet.pin(sheet.pricked)
	var off := wanted - _at
	if off.length() > NEAR:
		var way: Array[String] = []
		if absf(off.y) > 18.0:
			way.append("south" if off.y > 0.0 else "north")
		if absf(off.x) > 18.0:
			way.append("east" if off.x > 0.0 else "west")
		sound("moby_cabin_dividers", _on_table(_at), -16.0, 1.2)
		Captions.say(self, "Not there. The log says %s, farther %s." % [
				MobyCabinChartSheet.in_words(_where(sheet.pricked)), " and ".join(way)])
		return
	sheet.pricked += 1
	sound("moby_cabin_prick", _on_table(wanted), -4.0, randf_range(0.94, 1.06))
	Captions.say(self, _of_prick(sheet.pricked))
	if sheet.pricked == sheet.sightings.size():
		stage = MONTHS
		sheet.month = 6
	else:
		sound("page", Vector3(0.5, TOP, 0), -16.0)
	_show()


func _of_prick(count: int) -> String:
	match count:
		1:
			return "One. It could be anything."
		4:
			return "Four pricks, in three oceans. He gets about."
		9:
			return "Nine. There were already holes under some of them."
	return ""


func _where(index: int) -> Vector2:
	return Vector2(float(sheet.sightings[index].lon), float(sheet.sightings[index].lat))


func _turn_month(step: int) -> void:
	sheet.month = posmod(sheet.month - 1 + step, 12) + 1
	sound("moby_cabin_ratchet", Vector3(-0.5, TOP, 0.4), -16.0, 1.3)
	_show()


func _keep_month() -> void:
	if sheet.month != 1:
		var some := 0
		for i: int in sheet.sightings.size():
			some += int(sheet.in_season(i))
		Captions.say(self, "%s: %s. Turn on until they gather." % [_data.months[sheet.month - 1],
				["he was seen nowhere", "one prick, by itself", "two, a long way apart", "three, all on their way somewhere"][mini(some, 3)]])
		sound("moby_cabin_dividers", Vector3(0, TOP, 0), -18.0)
		return
	stage = RULE
	sheet.month = 0
	sound("moby_cabin_pencil", Vector3(-0.5, TOP, 0.4), -10.0)
	Captions.say(self, "“For there and then, for several consecutive years, Moby Dick had been periodically descried.”", 6.0)
	_at = MobyCabinChartSheet.PIXELS * Vector2(0.5, 0.4)
	_show()


## The two lines worth ruling: along the Line itself, and down the road to it.
func _best(kind: String) -> PackedVector2Array:
	if kind == "season":
		return PackedVector2Array([MobyCabinChartSheet.at(166, 0), MobyCabinChartSheet.at(-145, 0)])
	var from := MobyCabinChartSheet.at(146, 39)
	var way := (crossing() - from).normalized()
	return PackedVector2Array([from - way * 30.0, crossing() + way * 60.0])


static func crossing() -> Vector2:
	return MobyCabinChartSheet.at(-172, 0)


func _add_line(kind: String) -> void:
	_ruled.append(kind)
	sheet.lines.append(_best(kind))


func _rule() -> void:
	var along := Vector2.from_angle(_turn)
	var near := {"season": 0, "road": 0, "aside": 0}
	for i: int in sheet.sightings.size():
		if absf((sheet.pin(i) - _at).cross(along)) < 20.0:
			near[sheet.sightings[i].kind] += 1
	var kind := ""
	if near.season == 4 and absf(_turn) < 0.12:
		kind = "season"
	elif near.road == 3:
		kind = "road"
	sound("moby_cabin_pencil" if not kind.is_empty() else "moby_cabin_ruler", _on_table(_at), -5.0)
	if kind.is_empty():
		var count: int = near.season + near.road + near.aside
		Captions.say(self, ["That line goes nowhere he has been.", "One prick on that line. Any line can manage one.",
				"Two pricks on it. Two is only a coincidence with a ruler."][mini(count, 2)])
	elif kind in _ruled:
		Captions.say(self, "That one is ruled already. Now the other.")
	else:
		_add_line(kind)
		Captions.say(self, "Winter after winter, along the Line." if kind == "season" else "September, October, November: a road, and he keeps to it.", 4.5)
		if _ruled.size() == 2:
			stage = CROSS
			_at = MobyCabinChartSheet.PIXELS * Vector2(0.62, 0.42)
	_show()


func _set_dividers() -> void:
	if _at.distance_to(crossing()) > NEAR * 1.3:
		sound("moby_cabin_dividers", _on_table(_at), -14.0)
		Captions.say(self, "Where the two lines cross. The dividers know the place. Look how the paper is worn there.")
		return
	stage = WALK
	sheet.crossing = crossing()
	sheet.walked = 0.001
	sound("moby_cabin_prick", _on_table(crossing()), -2.0, 0.85)
	Captions.say(self, "The point goes into a hole that was here already.", 4.0)
	_walk = create_tween()
	_walk.tween_interval(1.6)
	for i: int in 24:
		_walk.tween_callback(func() -> void: sound("moby_cabin_dividers", _on_table(sheet.walker()), -13.0, 0.9 + 0.2 * (i % 2)))
		_walk.tween_method(func(value: float) -> void:
			sheet.walked = value
			_show(), i / 24.0, (i + 1) / 24.0, 0.24)
	_walk.tween_callback(_arrive)
	_show()


func _arrive() -> void:
	if _walk != null:
		_walk.kill()
	stage = DONE
	sheet.walked = 1.0
	sheet.crossing = crossing()
	Captions.say(self, "Around the Horn and up to the Line. She sails tonight, a year too late for this season and a year early for the next.", 7.0)
	Pequod.enter(self, "chart")
	fact("moby_chart")
	_show()


## “Almost every night some pencil marks were effaced, and others were substituted.”
func _rub_out() -> void:
	stage = PRICK
	sheet.pricked = 0
	sheet.walked = 0.0
	sheet.crossing = Vector2(-1, -1)
	sheet.lines.clear()
	_ruled.clear()
	sound("moby_cabin_cloth", Vector3(0, TOP, 0), -6.0)
	Captions.say(self, "Rubbed out. The holes stay.")
	_show()


func _show() -> void:
	var using := _station.in_use()
	var next: Dictionary = sheet.sightings[mini(sheet.pricked, sheet.sightings.size() - 1)]
	match stage:
		PRICK:
			sheet.note = "%s, %s. Lat. %s.\n%s" % [next.ship, next.date, MobyCabinChartSheet.in_words(_where(sheet.pricked)).replace(", ", ". Long. "), next.words]
			_station.say_hint(WHERE + "Prick the place the log gives      [Esc]  Leave")
		MONTHS:
			sheet.note = "Which season? Turn the months until the pricks gather."
			_station.say_hint("[A] [D]  Turn the months      [Space]  Keep this one      [Esc]  Leave")
		RULE:
			sheet.note = "Rule the line he keeps in winter, and the road he takes to it in autumn." if _ruled.is_empty() \
					else "Now the road: September, October, November." if "season" in _ruled else "Now the winter line, December to February."
			_station.say_hint("[Mouse] or [W] [S]  Walk the rulers      [A] [D] or [Wheel]  Turn them      [Space]  Rule a line      [Esc]  Leave")
		CROSS:
			sheet.note = "He goes down one line and along the other. Set the dividers where they cross."
			_station.say_hint(WHERE + "Set the dividers      [Esc]  Leave")
		WALK:
			sheet.note = "From Nantucket: so many leagues, so many days."
			_station.say_hint("")
		DONE:
			sheet.note = "The Season-on-the-Line. Lat. 0°. Long. 172° W. Be there first."
			_station.say_hint("[Space]  Rub it out and begin again      [Esc]  Leave")
	sheet.cursor = _at if using and stage in [PRICK, CROSS] else Vector2(-1, -1)
	if using:
		_hold_tools()
	_draw_again()


func _hold_tools() -> void:
	_put_down_tools()
	match stage:
		PRICK, CROSS, WALK:
			var spot := sheet.walker() if stage == WALK else _at
			_dividers.transform = Transform3D(Basis.from_euler(Vector3(-0.5, 0.9, 0)) * Basis.from_euler(Vector3(0, 0, -0.16)), Vector3.ZERO)
			_dividers.position = _on_table(spot) - _dividers.basis * Vector3(-sin(0.16) * 0.152, 0.15 - cos(0.16) * 0.152, 0)
		RULE:
			_ruler.transform = Transform3D(Basis(Vector3.UP, -_turn), _on_table(_at) + Vector3(0, 0.004, 0))


func _draw_again() -> void:
	sheet.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
