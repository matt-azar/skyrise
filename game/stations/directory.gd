extends ActivityStation
## The lobby directory. Lists every elevator stop. Origin is the board's face.

const ROOM := 1.06 # Height for the list, in meters.
const LINE := 0.085 # The most room a line takes.
const CREAM := Color("ece4cf")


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
	var step := minf(LINE, ROOM / stops.size())
	var y := 0.4
	for stop: Dictionary in stops:
		var here := int(stop.level) == 1
		var color := Color("7fd0a4") if here else CREAM
		_label(stop.label, step * 0.62, Vector3(-0.47, y, 0.01), "sign", color)
		_label(String(stop.name).to_upper(), step * 0.62, Vector3(-0.27, y, 0.01), "sign", color)
		if here:
			_label("YOU ARE HERE", step * 0.4, Vector3(0.5, y, 0.01), "sign", color, HORIZONTAL_ALIGNMENT_RIGHT)
		y -= step


func _label(text: String, height: float, at: Vector3, font: String, color: Color,
		side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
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
