extends ActivityStation
## The lobby directory. Lists every elevator stop. Origin is the board's face.


func _init() -> void:
	super()
	prompt = "Read directory"
	event_name = &"item_read"


func _ready() -> void:
	view = Marker3D.new()
	view.position.z = 1.0
	add_child(view)
	Blocks.add_shape(self, "Shape", Vector3(1.1, 1.5, 0.06), Vector3.ZERO)
	var stops := Building.stops()
	stops.reverse()
	var labels := PackedStringArray()
	var names := PackedStringArray()
	for stop: Dictionary in stops:
		labels.append(stop.label)
		names.append(stop.name)
	_label("DIRECTORY", 90, Vector3(-0.45, 0.6, 0.01))
	_label("\n".join(labels), 60, Vector3(-0.45, 0.42, 0.01))
	_label("\n".join(names), 60, Vector3(-0.27, 0.42, 0.01))


func _label(text: String, size: int, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.001
	label.outline_size = 0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.position = at
	add_child(label)
