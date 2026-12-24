extends ActivityStation
## The lobby directory. Lists every elevator stop, with the names of those the
## player has been to, in two columns from the top of the tower down. Origin is the
## board's face.

const ROOM := 1.06 # Height for the list, in meters.
const LINE := 0.085 # The most room a line takes.
const COLUMNS := 2
const WIDE := 0.5 # From one column to the next.
const PRINT := 0.72 # How much of its line the print fills.
const CREAM := Color("ece4cf")

var _names: Dictionary[Label3D, Dictionary] = {}


func _init() -> void:
	super()
	prompt = "Read directory"
	event_name = &"item_read"


func _ready() -> void:
	view = Marker3D.new()
	view.position = Vector3(0, -0.06, 1.0)
	add_child(view)
	Blocks.add_shape(self, "Shape", Vector3(1.1, 1.5, 0.06), Vector3.ZERO)
	_label("SKYRISE", 0.12, Vector3(0, 0.6, 0.01), "deco", Color("dcb768"), HORIZONTAL_ALIGNMENT_CENTER)
	var stops := Building.stops()
	stops.reverse()
	var rows := ceili(stops.size() / float(COLUMNS))
	var step := minf(LINE, ROOM / rows)
	for i: int in stops.size():
		var stop := stops[i]
		var left := -0.49 + i / rows * WIDE
		var y := 0.4 - i % rows * step
		var here := int(stop.level) == 1
		var color := Color("7fd0a4") if here else CREAM
		_label(stop.label, step * PRINT, Vector3(left, y, 0.01), "sign", color)
		_names[_label("", step * PRINT, Vector3(left + 0.055, y, 0.01), "sign", color)] = stop
		if here:
			_label("YOU ARE HERE", step * PRINT * 0.7, Vector3(left + WIDE - 0.03, y, 0.01), "sign", color, HORIZONTAL_ALIGNMENT_RIGHT)
	Visited.whenever(self, _show_names)


func _show_names() -> void:
	for label: Label3D in _names:
		label.text = Visited.name_of(_names[label]).to_upper()


func _label(text: String, height: float, at: Vector3, font: String, color: Color,
		side := HORIZONTAL_ALIGNMENT_LEFT) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.horizontal_alignment = side
	label.position = at
	add_child(label)
	return label
