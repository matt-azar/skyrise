class_name RestFoyerStallDoor
extends Door
## The door of a closet: wood below, opal glass above, and a sign that says whether
## somebody is in. One of them is engaged when the player comes. Nobody is in it.

const RAISED := 0.13

@export var engaged := false

var _knocks := 0
var _sign: Label3D


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position.x = -width / 2.0
	add_child(_hinge)
	var size := Vector3(width - 0.01, height - RAISED - 0.01, 0.03)
	var middle := Vector3(width / 2.0, RAISED + size.y / 2.0, 0)
	Blocks.add_shape(_hinge, "LeafShape", size, middle)
	var leaf := Node3D.new()
	_hinge.add_child(leaf)
	Blocks.add_mesh(leaf, "Low", Blocks.rounded_mesh(Vector3(size.x, 1.02, 0.028), 0.006, "rest_wood_loose"), Vector3(middle.x, RAISED + 0.51, 0))
	Blocks.add_mesh(leaf, "High", Blocks.rounded_mesh(Vector3(size.x, 0.13, 0.028), 0.006, "rest_wood_loose"), Vector3(middle.x, height - 0.075, 0))
	for side: float in [-1.0, 1.0]:
		Blocks.add_mesh(leaf, "Edge", Blocks.rounded_mesh(Vector3(0.07, size.y - 1.0, 0.028), 0.006, "rest_wood_loose"), Vector3(middle.x + side * (size.x / 2.0 - 0.035), RAISED + 0.5 + size.y / 2.0, 0))
	Blocks.add_mesh(leaf, "Glass", Blocks.box_mesh(Vector3(size.x - 0.12, size.y - 1.1, 0.008), "#f4e2b8 r0.5 g0.25"), Vector3(middle.x, RAISED + 1.02 + (size.y - 1.15) / 2.0, 0))
	for face: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]: # Stems, which part round the glass.
			var path := PackedVector3Array()
			for i: int in 13:
				var t := i / 12.0
				path.append(Vector3(middle.x + side * (0.03 + 0.2 * sin(t * PI) * (1.0 - 0.25 * t)), RAISED + 0.12 + t * (size.y - 0.3), face * 0.016))
			Blocks.add_mesh(leaf, "Stem", Shapes.tube(path, 0.008, Blocks.material("#b08a45 r0.34 m0.85"), 6), Vector3.ZERO)
		Blocks.add_mesh(leaf, "Knob", Shapes.sphere(Vector3.ONE * 0.042, Blocks.material("#b99a55 r0.28 m0.9"), 14), Vector3(width - 0.06, 1.0, face * 0.042))
		Blocks.add_mesh(leaf, "Plate", Blocks.rounded_mesh(Vector3(0.17, 0.045, 0.004), 0.001, "#efe6cc r0.6"), Vector3(middle.x, 1.09, face * 0.018))
	HotelPaper.merge(leaf)
	_sign = Label3D.new()
	_sign.font = Lettering.font("script")
	_sign.font_size = 64
	_sign.pixel_size = 0.032 / 64.0
	_sign.outline_size = 0
	_sign.position = Vector3(middle.x, 1.091, 0.021)
	_hinge.add_child(_sign)
	Blocks.light_from_probes(self)
	add_to_group(FloorManager.PERSIST)
	_handle = Interactable.new()
	_handle.position = middle
	_hinge.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", size + Vector3(0, 0, 0.04), Vector3.ZERO)
	_handle.used.connect(_on_used)
	_show()


func capture() -> Variant:
	return {"turn": _hinge.rotation.y if is_open else 0.0, "engaged": engaged}


func restore(state: Variant) -> void:
	if state is Dictionary:
		engaged = bool((state as Dictionary).get("engaged", engaged))
		super((state as Dictionary).get("turn", 0.0))


func _on_used(player: Player) -> void:
	if not engaged:
		super(player)
		return
	_knocks += 1
	Sounds.play(self, "hotel_knock", Vector3(0, 1.1, 0), -6.0)
	Captions.say(self, ["Nobody answers.", "\"One moment,\" says nobody.", "Something turns the paper over, and reads on."][(_knocks - 1) % 3])
	if _knocks == 3: # He leaves as soon as nobody can see him do it.
		var restaurant := Personne.of(self)
		if restaurant != null:
			await get_tree().create_timer(3.0, false).timeout
			restaurant.when_unseen(self, Vector3(0, 1.1, 0.02), func() -> void:
				Sounds.play(self, "hotel_flush", Vector3(0, 0.8, -0.8), -10.0)
				engaged = false
				open(null, true))


func _show() -> void:
	super()
	if _sign != null:
		_sign.text = "Engaged" if engaged else "Vacant"
		_sign.modulate = Color("7a2a22") if engaged else Color("14565c")
		if engaged:
			_handle.prompt = "Knock"
