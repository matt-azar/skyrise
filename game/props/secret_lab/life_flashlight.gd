class_name LabLifeFlashlight
extends Held
## An army flashlight. Specimen 9 chases its spot and lights up at it.

var is_on := false

var _light: SpotLight3D
var _lens: MeshInstance3D


func _init() -> void:
	super(&"flashlight", "Flashlight", Vector3(0.07, 0.07, 0.2))
	verb = "Switch on"
	pose = Transform3D(Basis.from_euler(Vector3(0.06, 0.1, 0)), Vector3(0.19, -0.2, -0.4))
	on_use = _switch
	var case_ := MeshInstance3D.new()
	case_.mesh = body_mesh()
	add_child(case_)
	_lens = MeshInstance3D.new()
	_lens.mesh = Shapes.sphere(Vector3(0.05, 0.05, 0.008), Blocks.material("#efe8d4 r0.2"), 16)
	_lens.position = Vector3(0, 0.032, -0.098)
	add_child(_lens)
	_light = SpotLight3D.new()
	_light.light_color = Color("fff0d0")
	_light.light_energy = 5.0
	_light.spot_range = 9.0
	_light.spot_angle = 9.0
	_light.spot_angle_attenuation = 0.4
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.position = Vector3(0, 0.032, -0.1)
	_light.hide()
	add_child(_light)


func _ready() -> void:
	set_process(false) # Here, because Godot turns it on just before.


static func body_mesh() -> ArrayMesh:
	const KEY := "lab life flashlight"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var along := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.032, 0.09))
	return Ironwork.join([[Ironwork.spun([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.019, 0.004), Vector2(0.019, 0.125), Vector2(0.03, 0.155), Vector2(0.031, 0.186), Vector2(0.026, 0.188), Vector2(0.024, 0.18), Vector2(0, 0.18)], "#5c5f46 r0.6", 18), along],
			[Ironwork.box(Vector3(0.012, 0.006, 0.026), 0.002, "#17130f r0.4"), Vector3(0, 0.053, 0.01)]], KEY)


func _switch(player: Player) -> void:
	is_on = not is_on
	_light.visible = is_on
	_lens.set_surface_override_material(0, Blocks.material("#fff0d0 g4" if is_on else "#efe8d4 r0.2"))
	Sounds.play(player.camera, "click", Vector3.ZERO, -14.0, 1.3)
	verb = "Switch off" if is_on else "Switch on"
	set_process(is_on)
	Hands.of(player).describe()


func _process(_delta: float) -> void:
	var guest := get_tree().get_first_node_in_group(LabLife.NINE) as LabLifeNine
	if guest == null:
		return
	var eye := guest.to_local(_light.global_position)
	var way := guest.global_basis.inverse() * -_light.global_basis.z
	if way.y > -0.02 or absf(eye.y) > 2.5:
		return
	var spot := eye - way * (eye.y / way.y)
	if spot.distance_to(eye) < 8.0 and absf(spot.x) < LabLifeNine.HALF.x and absf(spot.z) < LabLifeNine.HALF.y:
		guest.see_spot(guest.to_global(spot))
