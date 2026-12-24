extends Prop
## A motel ice bucket, to take down to the machine.

var _model: Held
var _spot: Interactable
var _taken: WeakRef


func _ready() -> void:
	_spot = handle("Take the ice bucket", Vector3(0.24, 0.3, 0.24), Vector3(0, 0.12, 0), _use)
	_model = make()
	add_child(_model)


static func make() -> Held:
	var made := Held.new(&"reststop_bucket", "Ice bucket", Vector3(0.2, 0.2, 0.2))
	Blocks.add_mesh(made, "Pail", Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.095, 0.17), Vector2(0.088, 0.17), Vector2(0.07, 0.01), Vector2(0, 0.01)]), Blocks.material("#7a4a28 r0.6")), Vector3.ZERO)
	Blocks.add_mesh(made, "Rim", Shapes.lathe(PackedVector2Array([Vector2(0.096, 0.155), Vector2(0.098, 0.175), Vector2(0.086, 0.175)]), Blocks.material("chrome")), Vector3.ZERO)
	var ice := Node3D.new()
	ice.name = "Ice"
	made.add_child(ice)
	for i: int in 12:
		var cube := Blocks.add_mesh(ice, "Cube", Blocks.rounded_mesh(Vector3.ONE * 0.042, 0.007, "#dcf2f4 r0.05 a0.65"), Vector3(0.055 * sin(i * 2.4), 0.13 + 0.012 * (i % 4), 0.055 * cos(i * 2.4)))
		cube.rotation = Vector3(i, i * 1.7, 0)
	ice.hide()
	made.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.36, -0.5))
	return made


func _use(player: Player) -> void:
	if _model.get_parent() == self:
		remove_child(_model)
		_taken = weakref(_model)
		Hands.of(player).take(_model)
	elif Hands.has(self, "reststop_bucket"):
		_model = Hands.of(player).give()
		add_child(_model)
		_model.transform = Transform3D.IDENTITY
	sound("office80_ceramic", Vector3.ZERO, -12.0, 1.1)


func _process(_delta: float) -> void:
	if _taken != null and _taken.get_ref() == null:
		_model = make()
		add_child(_model)
		_taken = null
	var here := is_instance_valid(_model) and _model.get_parent() == self
	_spot.enabled = here or Hands.has(self, "reststop_bucket")
	_spot.prompt = "Take the ice bucket" if here else "Put down the ice bucket"
