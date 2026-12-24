extends Prop
## A brass desk lamp with a glass shade and a chain.

var on := true

var _light: OmniLight3D
var _glass: StandardMaterial3D
var _chain: Node3D


func _ready() -> void:
	remember()
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.17, 0.008, 0.016)
	_glass.roughness = 0.12
	_glass.emission_enabled = true
	_glass.emission = Color(0.75, 0.06, 0.05)
	# Half a tube of oxblood glass, open underneath.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_glass)
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	const STEPS := 12
	const RADIUS := 0.062
	for i: int in STEPS + 1:
		var angle := lerpf(-1.45, 1.45, float(i) / STEPS)
		var way := Vector3(0, cos(angle), sin(angle))
		for x: float in [-0.13, 0.13]:
			tool.set_normal(way)
			tool.add_vertex(Vector3(x, 0.335, 0.02) + way * Vector3(1, RADIUS * 0.8, RADIUS))
	for i: int in STEPS:
		for corner: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 2 + corner)
	part(tool.commit(), Vector3.ZERO)
	for x: float in [-0.13, 0.13]:
		part(Shapes.sphere(Vector3(0.012, 0.1, 0.124), _glass, 14), Vector3(x, 0.335, 0.02))
	cylinder(0.011, 0.2, Vector3(0, 0.345, 0.02), "lamp_glow").rotation.z = PI / 2.0
	_chain = pivot(Vector3(0.06, 0.33, 0.04))
	tube([Vector3.ZERO, Vector3(0, -0.09, 0)], 0.0016, "brass", _chain)
	ball(0.007, Vector3(0, -0.095, 0), "brass", _chain)
	_light = lamp(Vector3(0, 0.3, 0.06), Color(1.0, 0.76, 0.46), 0.9, 2.6)
	handle("Pull the chain", Vector3(0.28, 0.34, 0.2), Vector3(0, 0.24, 0.02), func(_by: Player) -> void:
		on = not on
		sound("click", Vector3(0, 0.3, 0), -8.0, 0.9)
		var pull := create_tween()
		pull.tween_property(_chain, "position:y", 0.31, 0.06)
		pull.tween_property(_chain, "position:y", 0.33, 0.2).set_trans(Tween.TRANS_BACK)
		_update())
	_update()
	Blocks.light_from_probes(self)


func _update() -> void:
	_light.visible = on
	_glass.emission_energy_multiplier = 0.22 if on else 0.0
	for node: Node in get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).mesh is CylinderMesh:
			(node as MeshInstance3D).visible = on


func capture() -> bool:
	return on


func restore(state: bool) -> void:
	on = state
	_update()
