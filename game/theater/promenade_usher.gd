class_name PromenadeUsher
extends Prop
## An usher's stand with the rules on it and a flashlight to borrow.

const LIGHT := &"flashlight"
const SLOPE := deg_to_rad(14)

var _torch: Node3D
var _spot: Interactable
var _gone := false


func _ready() -> void:
	words("USHER", 0.05, Vector3(0, 0.855, 0.1585), Color(0.13, 0.07, 0.03), "deco")
	var rules := Document.new()
	rules.name = "Rules"
	rules.text = "theater/usher_rules"
	rules.position = Vector3(-0.1, 1.0935, -0.012)
	rules.rotation = Vector3(SLOPE, 0.05, 0)
	add_child(rules)
	_torch = torch_model()
	_torch.position = Vector3(0.17, 1.088, 0.0)
	_torch.rotation = Vector3(SLOPE, 0.12, 0)
	add_child(_torch)
	_spot = handle("Take the flashlight", Vector3(0.15, 0.1, 0.32), Vector3(0.17, 1.12, 0), func(player: Player) -> void:
		if Hands.has(self, LIGHT):
			Hands.of(player).discard()
			_gone = false
		elif not _gone:
			Hands.of(player).take(flashlight())
			_gone = true
		sound("button", _torch.position, -12.0, 1.2))
	Blocks.light_from_probes(self)


func _process(_delta: float) -> void:
	var carrying := Hands.has(self, LIGHT)
	_gone = _gone or carrying
	_torch.visible = not _gone
	_spot.enabled = carrying or not _gone
	_spot.prompt = "Put back the flashlight" if carrying else "Take the flashlight"


## A flashlight lying along z, its lens toward -z.
static func torch_model() -> Node3D:
	var root := Node3D.new()
	var barrel := Blocks.add_mesh(root, "Barrel", Shapes.lathe(PackedVector2Array([Vector2(0, -0.1), Vector2(0.014, -0.1), Vector2(0.0165, -0.094), Vector2(0.0165, 0.035), Vector2(0.027, 0.066), Vector2(0.029, 0.07), Vector2(0.029, 0.092), Vector2(0.026, 0.094), Vector2(0.024, 0.09)]), Blocks.material("brass"), 20), Vector3(0, 0.029, 0))
	barrel.rotation.x = -PI / 2.0
	var grip := Blocks.add_mesh(root, "Grip", Shapes.lathe(PackedVector2Array([Vector2(0.0166, -0.082), Vector2(0.018, -0.08), Vector2(0.018, 0.014), Vector2(0.0166, 0.016)]), Blocks.material("#33090c r0.5"), 20), Vector3(0, 0.029, 0))
	grip.rotation.x = -PI / 2.0
	Blocks.add_mesh(root, "Switch", Blocks.rounded_mesh(Vector3(0.008, 0.007, 0.02), 0.003, "chrome"), Vector3(0, 0.0475, -0.026))
	ManagerParts.merge(root)
	return root


static func flashlight() -> Held:
	var item := Held.new(LIGHT, "Usher's flashlight", Vector3(0.06, 0.06, 0.2))
	item.mass = 0.4
	item.verb = "Switch on"
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(5), deg_to_rad(5), 0)), Vector3(0.17, -0.19, -0.36))
	item.add_child(torch_model())
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color(0.75, 0.7, 0.6)
	lens.roughness = 0.1
	lens.emission = Color(1.0, 0.86, 0.6)
	lens.emission_energy_multiplier = 6.0
	var glass := QuadMesh.new()
	glass.size = Vector2.ONE * 0.034
	glass.material = lens
	var pane := Blocks.add_mesh(item, "Lens", glass, Vector3(0, 0.029, -0.0905))
	pane.rotation.y = PI
	var beam := SpotLight3D.new()
	beam.name = "Beam"
	beam.position = Vector3(0, 0.029, -0.1)
	beam.light_color = Color(1.0, 0.87, 0.66)
	beam.light_energy = 5.0
	beam.light_specular = 0.4
	beam.spot_range = 18.0
	beam.spot_angle = 23.0
	beam.spot_attenuation = 0.9
	beam.spot_angle_attenuation = 0.7
	beam.shadow_enabled = false
	beam.light_bake_mode = Light3D.BAKE_DISABLED
	beam.hide()
	item.add_child(beam)
	item.data = {"on": false}
	item.on_use = func(player: Player) -> void:
		item.data.on = not item.data.on
		beam.visible = item.data.on
		lens.emission_enabled = item.data.on
		item.verb = "Switch off" if item.data.on else "Switch on"
		Sounds.play(item, "click", Vector3.ZERO, -8.0, 1.1)
		Hands.of(player).describe()
	return item
