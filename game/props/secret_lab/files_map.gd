class_name LabFilesMap
extends Prop
## The wall of sightings: the country, and this building, with a pin for each report. A string
## joins those in the country by date. The words are in data/secret_lab/files_map.json.

const SIZE := Vector2(3.9, 1.95)
const LOW := Vector3(0, 0.055, 0.0245) # The middle of the sheet's lower edge
const DATA := "res://data/secret_lab/files_map.json"

## {at, place, date, text, level}, from west to east and then up the building.
var pins: Array[Dictionary] = []
var picked := 0

var _data: Dictionary
var _station: PropStation
var _card: Node3D
var _heading: Label3D
var _body: Label3D
var _ring: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	_data = Building.read_json(DATA)
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://art/textures/lab_files/map.webp") as Texture2D
	paper.roughness = 0.9
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = paper
	part(sheet, LOW + Vector3(0, SIZE.y / 2, 0))
	_collect()
	_make_pins()
	_ring = part(Shapes.lathe(PackedVector2Array([Vector2(0.014, 0), Vector2(0.018, 0), Vector2(0.018, 0.002), Vector2(0.014, 0.002)]), Blocks.material("#e4dfcd g1.2"), 24), Vector3.ZERO)
	_ring.rotation.x = PI / 2
	_ring.hide()
	_card = pivot(Vector3.ZERO)
	box(Vector3(0.36, 0.2, 0.002), Vector3.ZERO, "#ece6d4 r0.9", _card)
	box(Vector3(0.36, 0.034, 0.0024), Vector3(0, 0.083, 0), "#d3c5a2 r0.9", _card)
	_heading = words("", 0.021, Vector3(-0.17, 0.083, 0.002), Color("26241f"), "typed", _card)
	_body = words("", 0.0205, Vector3(-0.168, 0.052, 0.002), Color("26241f"), "typed", _card)
	for label: Label3D in [_heading, _body]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body.width = 0.335 / _body.pixel_size
	_card.scale = Vector3.ONE * 1.25
	_card.hide()
	_station = station("Read the pins", "[A] [D]  Next pin      [W] [S]  Country or building      [Esc]  Step away", Vector3(3.9, 1.9, 0.06), Vector3(0, 1.03, 0.04), Vector3(0, 1.06, 1.7), Vector3(0, 1.03, 0))
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		_ring.show()
		_card.show()
		_pick(picked, true))
	_station.finished.connect(func() -> void:
		_ring.hide()
		_card.hide())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			_pick(picked + 1)
		elif event.is_action_pressed(&"left"):
			_pick(picked - 1)
		elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
			var first := _first_in_building()
			_pick(0 if picked >= first else first))


## Every report: those in the country, and those from floors of the building as it is now.
func _collect() -> void:
	for pin: Dictionary in _data.country:
		pins.append({"at": _on_board(pin.at[0], pin.at[1]), "place": pin.place, "date": pin.date, "text": pin.text, "level": 0})
	pins.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Vector3).x < (b.at as Vector3).x)
	var shaft: Dictionary = _data.shaft
	var done: Array[String] = []
	for stop: Dictionary in Building.stops():
		if String(stop.floor) in done:
			continue
		done.append(String(stop.floor))
		var level := int(stop.level)
		if report_for(level).is_empty():
			continue
		var side := (1.0 if done.size() % 2 else -1.0) * (0.14 + 0.09 * (done.size() % 3))
		var title: String = (Building.read_json("res://data/building.json").directory as Dictionary).get(stop.floor, stop.name)
		pins.append({"at": _on_board(float(shaft.x) + side * float(shaft.wide), lerpf(shaft.low, shaft.high, (level + 9) / 90.0)), "place": "%s. %s" % [stop.label, title],
				"date": "%s %d" % [["Feb", "Apr", "Jul", "Sep", "Dec"][absi(level * 7) % 5], 1948 + absi(level * 5) % 14], "text": report_for(level), "level": level})


## What was seen on a floor, by its lowest level.
func report_for(level: int) -> String:
	return String((_data.tower as Dictionary).get(str(level), ""))


func _first_in_building() -> int:
	return (_data.country as Array).size()


func _on_board(across: float, up: float) -> Vector3:
	return LOW + Vector3((across - 0.5) * SIZE.x, up * SIZE.y, 0.001)


func _make_pins() -> void:
	var pin := LabFilesArt.new()
	pin.ball(Vector3.ONE * 0.023, Vector3(0, 0, 0.02), "#ffffff r0.3", Vector3.ZERO, 8)
	pin.cylinder(0.0012, 0.014, Vector3(0, 0, 0.007), "#a9adae r0.3 m0.85", Vector3(90, 0, 0), 5)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = pin.build()
	many.instance_count = pins.size()
	for i: int in pins.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, pins[i].at))
		many.set_instance_color(i, Color("a02c22"))
	var heads := MultiMeshInstance3D.new()
	heads.multimesh = many
	add_child(heads)
	# String between the reports in the country, in the order they came in
	var order: Array = range(_first_in_building())
	order.sort_custom(func(a: int, b: int) -> bool: return _when(pins[a].date) < _when(pins[b].date))
	var made := part(_strung(order.map(func(i: int) -> Vector3: return pins[i].at)), Vector3.ZERO)
	made.material_override = Blocks.material("#8a2f26 r0.95")


static func _when(date: String) -> int:
	return date.get_slice(" ", 1).to_int() * 12 + ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(date.get_slice(" ", 0))


## A slack string round a list of pins.
func _strung(points: Array) -> ArrayMesh:
	var art := LabFilesArt.new()
	for i: int in points.size() - 1:
		var a := (points[i] as Vector3) + Vector3(0, 0, 0.011)
		var b := (points[i + 1] as Vector3) + Vector3(0, 0, 0.011)
		var middle := (a + b) / 2 + Vector3(0, -0.012 - 0.02 * a.distance_to(b), 0.003)
		art.tube([a, middle, b], 0.0022, "#ffffff r0.95", 4)
	return art.build()


func _pick(to: int, quietly := false) -> void:
	picked = posmod(to, pins.size())
	var pin := pins[picked]
	var at: Vector3 = pin.at
	_ring.position = at + Vector3(0, 0, 0.003)
	_heading.text = "%s,  %s" % [pin.place, pin.date]
	_heading.pixel_size = minf(0.021, 0.34 / maxf(Lettering.font("typed").get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0, 1.0)) / 64.0
	_body.text = pin.text
	var side := -1.0 if at.x > 0.9 else 1.0
	_card.position = Vector3(at.x + side * 0.28, clampf(at.y + 0.02, 0.25, 1.8), 0.045)
	if not quietly:
		sound("page", at, -14.0, randf_range(1.1, 1.3))
	var eye := Vector3(clampf(at.x + side * 0.12, -1.65, 1.65), clampf(at.y, 0.45, 1.6), 0.78)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_station.view, "position", eye - _station.position, 0.45)


## Goes to one pin, for pictures: a level of the building.
func jump(level: int) -> void:
	for i: int in range(_first_in_building(), pins.size()):
		if int(pins[i].level) == level:
			_pick(i, true)
