class_name LibStacksCase
extends LibCase
## An iron case in the stacks: a LibCase with a label at each end of the row, a
## tab under each real book, and a sheet that hides what stands behind it.
##
## The label gives the first and last mark in the case. One without real books
## says what else is in it.

const HIDES := 4.2 ## How far past its end the books are still drawn one by one.
const CARD := "#d9c9a0 r0.95"
const INK := Color("2a2622")

@export var says := ""


func _ready() -> void:
	super()
	var wide := bays * BAY
	(get_node(^"Books") as GeometryInstance3D).visibility_range_end = wide / 2.0 + HIDES
	(get_node(^"BooksFar") as GeometryInstance3D).visibility_range_begin = wide / 2.0 + HIDES
	# The flat picture's cloths as the shader wants them, or it is paler than the books.
	var cloths: PackedVector3Array = []
	for cloth: String in CLOTHS:
		var color := Color(cloth).srgb_to_linear()
		cloths.append(Vector3(color.r, color.g, color.b))
	((get_node(^"BooksFar") as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"cloths", cloths)
	var hidden := OccluderInstance3D.new()
	var sheet := QuadOccluder3D.new()
	sheet.size = Vector2(wide, shelves * STEP + FIRST - 0.1)
	hidden.occluder = sheet
	hidden.position.y = sheet.size.y / 2.0 + 0.05
	add_child(hidden)
	for side: float in [-1.0, 1.0]:
		var label := words(told(), 0.062 if says.is_empty() else 0.036, Vector3(side * (wide / 2.0 + 0.012 + 0.038), 1.595, 0), INK, "serif_bold")
		label.rotation.y = side * PI / 2.0
		label.width = 0.25 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.line_spacing = -14.0
		label.visibility_range_end = 9.0
		label.name = "Label"
	for id: String in _real:
		var spot: Transform3D = _real[id].at
		var tab := pivot(Vector3.ZERO)
		tab.transform = spot
		tab.position += spot.basis * Vector3(0, -0.015, 0.022)
		var card := box(Vector3(0.05, 0.028, 0.004), Vector3.ZERO, CARD, tab)
		card.visibility_range_end = 8.0
		words(String((_real[id].entry as Dictionary).mark), 0.019, Vector3(0, 0, 0.0025), INK, "serif_bold", tab).visibility_range_end = 5.0


## What the label says: "D 3 – 14".
func told() -> String:
	if not says.is_empty():
		return says
	var books := LibBooks.in_case(case_id)
	if books.is_empty():
		return "Room for more"
	return "%s – %s" % [books[0].mark, String(books[-1].mark).get_slice(" ", 1)]
