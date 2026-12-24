extends ActivityStation
## Focusing the picture: a look through the port beside the projector, with a
## hand on the lens.

var _theater: Theater


func _init() -> void:
	super()
	prompt = "Look through the port and focus"
	hint = "[A] [D]  Turn the lens"


func _ready() -> void:
	Blocks.add_shape(self, "Shape", Vector3(0.5, 0.42, 0.08), Vector3.ZERO)
	FloorManager.when_complete(_place)


func _place() -> void:
	_theater = Theater.of(self)
	view = Marker3D.new()
	add_child(view)
	view.position = Vector3(0, 0, -0.1)
	if _theater != null: # Straight at the picture, nearer than the glass would allow.
		var picture := _theater.global_position + Vector3.UP * Theater.MIDDLE
		view.global_position = view.global_position.lerp(picture, 0.34)
		view.look_at(picture)


func _process(delta: float) -> void:
	if player == null or _theater == null:
		return
	var turn := Input.get_axis(&"left", &"right")
	_theater.focus = clampf(_theater.focus + turn * delta * 0.16, 0.0, 1.0)
