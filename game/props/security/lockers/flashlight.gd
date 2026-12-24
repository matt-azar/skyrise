class_name SecurityFlashlight
extends Held
## A guard's flashlight. It stays lit when it is put down.

const BLACK := "#15171a r0.35 m0.4"

var on := false

var _beam: SpotLight3D
var _glass: MeshInstance3D


func _init() -> void:
	super(&"flashlight", "Flashlight", Vector3(0.06, 0.06, 0.26))
	verb = "Switch on"
	data = {"metal": true}
	pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.06, 0)), Vector3(0.2, -0.25, -0.42))
	add_child(shape())
	_glass = MeshInstance3D.new()
	_glass.mesh = Blocks.cylinder_mesh(Vector3(0.05, 0.004, 0.05), "#cfd6d2 r0.1")
	_glass.position = Vector3(0, 0.03, -0.128)
	_glass.rotation.x = PI / 2.0
	add_child(_glass)
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, 0.03, -0.14)
	_beam.light_color = Color("ffe9c0")
	_beam.light_energy = 5.0
	_beam.spot_range = 16.0
	_beam.spot_angle = 24.0
	_beam.spot_angle_attenuation = 0.7
	_beam.light_bake_mode = Light3D.BAKE_DISABLED
	_beam.visible = false
	add_child(_beam)
	on_use = func(player: Player) -> void:
		switch_to(not on)
		Sounds.play(player.camera, "security_lockers_click", Vector3(0.1, -0.2, -0.3), -8.0, 1.1 if on else 0.95)
		Hands.of(player).describe()


## It points along -Z.
static func shape() -> MeshInstance3D:
	var made := Office80Weld.new()
	made.lathe([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.018, 0.004), Vector2(0.018, 0.17), Vector2(0.021, 0.18), Vector2(0.03, 0.215), Vector2(0.03, 0.25), Vector2(0.027, 0.252)], Vector3(0, 0.03, 0.12), BLACK, Vector3(-90, 0, 0))
	for i: int in 5:
		made.cylinder(0.0188, 0.004, Vector3(0, 0.03, 0.1 - i * 0.022), "#2b2f33 r0.5", Vector3(90, 0, 0))
	made.box(Vector3(0.012, 0.006, 0.026), Vector3(0, 0.05, -0.03), "#8c2f22 r0.4")
	var node := MeshInstance3D.new()
	node.mesh = made.done()
	return node


func switch_to(now: bool) -> void:
	on = now
	_beam.visible = now
	(_glass.mesh as CylinderMesh).material = Blocks.material("#fff2d0 g3" if now else "#cfd6d2 r0.1")
	verb = "Switch off" if now else "Switch on"
