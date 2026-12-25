extends Prop
## The architect's model of the whole tower. Each button on its desk sends a
## bead of light up the shaft and lights that level. The buttons come from the
## elevator's stops, so new floors appear by themselves.

const FLOORS := 84
const STOREY := 0.0255
const BASE := 0.79
const WIDE := 0.268
const DEEP := 0.2
const DESK := Vector3(0, 0.86, 0.93)
const TILT := 0.42
const DARK := "#8a8470 r0.4"
const BRIGHT := "#ffd68a r0.4 g2.2"

var lit: Dictionary[int, bool] = {}

var _bands: Dictionary[int, MeshInstance3D] = {}
var _caps: Dictionary[int, MeshInstance3D] = {}
var _bead: MeshInstance3D
var _glow: OmniLight3D
var _climb: Tween


func _ready() -> void:
	remember()
	_build_tower()
	var desk := pivot(DESK)
	desk.rotation.x = TILT
	var stops := Building.stops_above_ground()
	stops.reverse()
	var columns := clampi(ceili(stops.size() / 7.0), 2, 3)
	var rows := ceili(float(stops.size()) / columns)
	var step := minf(0.07, 0.3 / rows)
	for i: int in stops.size():
		var level := int(stops[i].level)
		var at := Vector3((i / rows - (columns - 1) / 2.0) * 0.92 / columns, 0.012, -0.105 + (i % rows) * step)
		var cap := rounded(Vector3(0.05, 0.016, minf(step * 0.66, 0.036)), 0.004, at + Vector3(-0.4 / columns, 0, 0), DARK, desk)
		_caps[level] = cap
		var name_plate := words("", step * 0.4, at + Vector3(-0.4 / columns + 0.045, 0.001, 0), Color("efe0b4"), "sign", desk)
		name_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_plate.rotation.x = -PI / 2.0
		name_plate.visibility_range_end = 5.0
		var button := handle("", Vector3(0.88 / columns, 0.03, step * 0.94), at, func(_player: Player) -> void: press_level(level), desk)
		button.name = "Level%d" % level
		Visited.whenever(button, func() -> void:
			name_plate.text = "%s   %s" % [stops[i].label, Visited.name_of(stops[i])]
			button.prompt = Visited.line_of(stops[i]))
	var all := handle("Light every level", Vector3(0.2, 0.04, 0.05), Vector3(0, 0.012, -0.165), func(_player: Player) -> void: _toggle_all(), desk)
	all.name = "All"
	rounded(Vector3(0.12, 0.014, 0.028), 0.004, Vector3(0, 0.012, -0.165), "#1f6a46 r0.35", desk)
	var title := words("ALL", 0.016, Vector3(0, 0.0205, -0.165), Color("efe0b4"), "sign", desk)
	title.rotation.x = -PI / 2.0
	title.visibility_range_end = 5.0


func capture() -> Variant:
	return lit.keys()


func restore(state: Variant) -> void:
	for level: Variant in state:
		if _bands.has(int(level)):
			_set_lit(int(level), true)


func press_level(level: int) -> void:
	var cap := _caps[level]
	sound("button", DESK, -12.0)
	var tap := create_tween()
	tap.tween_property(cap, "position:y", 0.006, 0.05)
	tap.tween_property(cap, "position:y", 0.012, 0.1)
	if _climb != null and _climb.is_running():
		_climb.kill()
		_bead.hide()
	if lit.has(level):
		_set_lit(level, false)
		return
	# The bead rides up first, as you would.
	lit[level] = true
	(cap.mesh as ArrayMesh).surface_set_material(0, Blocks.material(BRIGHT))
	var top := _height(level)
	_bead.position.y = BASE
	_bead.show()
	_climb = create_tween()
	_climb.tween_property(_bead, "position:y", top, 0.25 + 1.6 * level / FLOORS).set_trans(Tween.TRANS_SINE)
	_climb.tween_callback(func() -> void: sound("elevator_ding", Vector3(0, top, 0), -20.0, 1.6))
	_climb.finished.connect(_bead.hide)
	# Even if another button is pressed first, this level lights.
	get_tree().create_timer(0.25 + 1.6 * level / FLOORS, false).timeout.connect(func() -> void:
		if lit.has(level):
			_set_lit(level, true))
	fact("tower_model:%d" % level)


func _toggle_all() -> void:
	sound("switch", DESK, -8.0)
	var now := lit.size() < _bands.size()
	for level: int in _bands:
		_set_lit(level, now)


func _set_lit(level: int, now: bool) -> void:
	if now:
		lit[level] = true
	else:
		lit.erase(level)
	_bands[level].visible = now
	(_caps[level].mesh as ArrayMesh).surface_set_material(0, Blocks.material(BRIGHT if now else DARK))
	_glow.visible = not lit.is_empty()
	if not lit.is_empty():
		var sum := 0.0
		for each: int in lit:
			sum += _height(each)
		_glow.position.y = sum / lit.size()


func _height(level: int) -> float:
	return BASE + (level - 0.5) * STOREY


func _build_tower() -> void:
	var tall := FLOORS * STOREY
	box(Vector3(WIDE, tall, DEEP), Vector3(0, BASE + tall / 2.0, 0), "#18242a r0.12 m0.3")
	var floors: Array[Transform3D] = []
	for i: int in FLOORS:
		floors.append(Transform3D(Basis.IDENTITY, Vector3(0, BASE + i * STOREY + 0.004, 0)))
	_many(Vector3(WIDE + 0.004, 0.008, DEEP + 0.004), floors, "#b8ac94 r0.6")
	var fins: Array[Transform3D] = []
	for i: int in 21:
		for side: float in [-1.0, 1.0]:
			fins.append(Transform3D(Basis.IDENTITY, Vector3((i / 20.0 - 0.5) * WIDE, BASE + tall / 2.0, side * (DEEP / 2.0 + 0.003))))
	for i: int in 16:
		for side: float in [-1.0, 1.0]:
			fins.append(Transform3D(Basis.IDENTITY, Vector3(side * (WIDE / 2.0 + 0.003), BASE + tall / 2.0, (i / 15.0 - 0.5) * DEEP)))
	_many(Vector3(0.0022, tall, 0.0022), fins, "#cbbfa5 r0.5")
	box(Vector3(WIDE * 0.6, 0.03, DEEP * 0.6), Vector3(0, BASE + tall + 0.015, 0), "#8f8672 r0.7")
	cylinder(0.0015, 0.16, Vector3(0, BASE + tall + 0.1, 0), "#a9854a r0.32 m1")
	for stop: Dictionary in Building.stops_above_ground():
		var level := int(stop.level)
		if level > FLOORS:
			continue
		var band := box(Vector3(WIDE + 0.009, STOREY * 0.94, DEEP + 0.009), Vector3(0, _height(level), 0), BRIGHT)
		band.hide()
		_bands[level] = band
	_bead = ball(0.008, Vector3(0, BASE, DEEP / 2.0 + 0.012), "#fff0c8 g5")
	_bead.hide()
	_glow = lamp(Vector3(0, BASE + 0.5, 0.5), Color("ffcf80"), 0.5, 2.2)
	_glow.hide()


func _many(size: Vector3, places: Array[Transform3D], paint: String) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.box_mesh(size, paint)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.visibility_range_end = 22.0
	add_child(node)
