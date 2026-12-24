extends Prop
## The feeding chart: who eats what, and which tanks have been fed today.
## It fills itself in, and somebody wipes it for the next day.

const SIZE := Vector2(1.56, 1.2)
const PIXELS := Vector2i(1430, 1100)
## Counted from opening day, June 2, 1962.
const FIRST_DAY := 23581
## Tanks that need nobody, with what the board says.
const BY_THEMSELVES := {"jellies": "brine, by itself"}

var day := FIRST_DAY
## Tank id to the food it had.
var fed: Dictionary = {}

var _sheet: SubViewport
var _station: PropStation


func _ready() -> void:
	remember()
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_sheet.transparent_bg = false
	add_child(_sheet)
	var board := Board.new()
	board.chart = self
	board.size = Vector2(PIXELS)
	_sheet.add_child(board)
	var face := QuadMesh.new()
	face.size = SIZE
	var material := StandardMaterial3D.new()
	material.albedo_texture = _sheet.get_texture()
	material.roughness = 0.25
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.emission_enabled = true # Enough to read by.
	material.emission_texture = _sheet.get_texture()
	material.emission_energy_multiplier = 0.1
	face.material = material
	part(face, Vector3(0, 1.58, 0.032)).name = "Face"
	_station = station("Read the feeding chart", "", Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 1.58, 0.03), Vector3(0, 1.58, 0.93), Vector3(0, 1.58, 0))
	Facts.event.connect(_on_event)
	redraw()


func _on_event(event: StringName, data: Dictionary) -> void:
	var subject := String(data.get("subject", ""))
	if event != &"device_used" or not subject.ends_with("_fed"):
		return
	var tank := subject.trim_suffix("_fed")
	if tank not in rows() or fed.has(tank):
		return
	fed[tank] = String(data.get("food", ""))
	redraw()
	if is_done():
		sound("aquarium_chord", Vector3(0, 1.6, 0.1), -10.0)
		Captions.say(self, "Everybody has been fed. The chart is full.")
		fact("aquarium_everybody_fed")


## The tanks on the chart, in the order a visit meets them.
func rows() -> Array[String]:
	var found: Array[String] = []
	for id: String in SeaLife.tanks():
		if not BY_THEMSELVES.has(id) and not KeepersKit.diet_of(id).is_empty():
			found.append(id)
	return found


## Every tank that has a hatch on this floor has been fed.
func is_done() -> bool:
	var hatches := get_tree().get_nodes_in_group(&"aq_chutes")
	var wanted: Array[String] = []
	for hatch: Node in hatches:
		var id := String(hatch.get(&"tank_id"))
		if id in rows() and id not in wanted:
			wanted.append(id)
	return not wanted.is_empty() and wanted.all(func(id: String) -> bool: return fed.has(id))


func redraw() -> void:
	KeepersKit.wipe(_sheet.get_child(0) as Board)
	(_sheet.get_child(0) as Board).queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func capture() -> Variant:
	return {"day": day, "fed": fed}


func restore(state: Variant) -> void:
	day = int((state as Dictionary).get("day", FIRST_DAY))
	fed = ((state as Dictionary).get("fed", {}) as Dictionary).duplicate()
	if is_done(): # Wiped overnight, whoever does that.
		day += 1
		fed.clear()
	redraw()


class Board extends Control:
	const INK := Color("22405c")
	const LEFT := 60.0
	const COLUMNS: Array[float] = [60.0, 520.0, 1130.0]

	var chart: Node

	func _draw() -> void:
		var hand := Lettering.font("hand")
		var print_font := Lettering.font("sign")
		draw_rect(Rect2(Vector2.ZERO, size), Color("eceee9"))
		# What yesterday left behind.
		for i: int in 14:
			var at := Vector2(fposmod(i * 397.0, 1300.0), 160 + fposmod(i * 211.0, 860.0))
			draw_set_transform(at, 0.1 * sin(i * 3.0))
			draw_rect(Rect2(0, 0, 210, 26), Color(0.45, 0.55, 0.65, 0.045))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(0, 0, size.x, 96), Color("2c5a50"))
		KeepersKit.ink(self, print_font, Vector2(LEFT, 66), "FEEDING CHART", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color("f2efe2"))
		KeepersKit.ink(self, hand, Vector2(size.x - 420, 68), "Day %s" % _thousands(int(chart.get(&"day"))), HORIZONTAL_ALIGNMENT_RIGHT, 360, 56, Color("f2efe2"))
		var tanks: Array[String] = chart.call(&"rows")
		var step := minf(66.0, 800.0 / (tanks.size() + 2))
		var y := 168.0
		for id: String in tanks:
			_row(y, step, KeepersKit.tank_name(id), INK, hand)
			var x := COLUMNS[1]
			for food: StringName in KeepersKit.diet_of(id):
				draw_circle(Vector2(x + 14, y - 13), 13, Color(String(KeepersKit.FOODS[food].color)))
				KeepersKit.ink(self, hand, Vector2(x + 36, y), String(food), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, INK)
				x += 60 + hand.get_string_size(String(food), HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
			_box(y, (chart.get(&"fed") as Dictionary).has(id), Color("1f7a3c"))
			y += step
		for id: String in (chart.get(&"BY_THEMSELVES") as Dictionary):
			if SeaLife.tanks().has(id):
				_row(y, step, KeepersKit.tank_name(id), INK, hand)
				KeepersKit.ink(self, hand, Vector2(COLUMNS[1], y), String(chart.get(&"BY_THEMSELVES")[id]), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, INK.lightened(0.3))
				_box(y, true, Color("1f7a3c"))
				y += step
		# In another hand, and always done.
		var other := Color("8a2f3a")
		_row(y, step, "10", other, hand)
		_box(y, true, other)
		var foot: String = "All fed. Thank you. Same again tomorrow." if chart.call(&"is_done") else "Buckets are in the refrigerator. Match the color on the hatch."
		KeepersKit.ink(self, hand, Vector2(LEFT, size.y - 40), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color("a03028"))
		KeepersKit.dry(self)

	func _row(y: float, step: float, title: String, ink: Color, font: Font) -> void:
		draw_line(Vector2(LEFT - 20, y + step * 0.26), Vector2(size.x - 40, y + step * 0.26), Color(0.13, 0.25, 0.36, 0.22), 2.0)
		KeepersKit.ink(self, font, Vector2(LEFT, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, ink)

	func _box(y: float, ticked: bool, ink: Color) -> void:
		var corner := Vector2(size.x - 130, y - 36)
		draw_rect(Rect2(corner, Vector2(38, 38)), Color("22405c"), false, 3.0)
		if ticked:
			draw_polyline(PackedVector2Array([corner + Vector2(4, 18), corner + Vector2(15, 34), corner + Vector2(48, -12)]), ink, 6.0, true)

	func _thousands(number: int) -> String:
		return "%d,%03d" % [number / 1000, number % 1000]
