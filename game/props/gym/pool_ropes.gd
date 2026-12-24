extends Prop
## The two lane ropes and the reel they wind up on. The crank draws them out or in.

const ROPES: Array[float] = [13.1, 15.6]
const STEP := 0.108
const COUNT := 230
const SECONDS := 5.0

var _pool: GymPool
var _look := ShaderMaterial.new()
var _drum: Node3D
var _coil: MeshInstance3D
var _out := 1.0
var _handle: Interactable


func _ready() -> void:
	_pool = GymPool.of(self)
	_look.shader = load(GymPool.FOLDER + "pool_rope.gdshader") as Shader
	var bead := CylinderMesh.new()
	bead.top_radius = 0.052
	bead.bottom_radius = 0.052
	bead.height = 0.09
	bead.radial_segments = 10
	bead.rings = 0
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = true
	made.mesh = bead
	made.instance_count = COUNT * 2
	var turn := Basis(Vector3.RIGHT, PI / 2.0)
	for rope: int in 2:
		for i: int in COUNT:
			var z := 12.42 - i * STEP
			made.set_instance_transform(rope * COUNT + i, Transform3D(turn, Vector3(ROPES[rope], GymPool.WATER_Y + 0.012, z)))
			var color := Color("1f57b8") if absf(z) > 7.5 or i % 8 < 4 else Color("f1ece0")
			made.set_instance_custom_data(rope * COUNT + i, color.srgb_to_linear())
	var line := MultiMeshInstance3D.new()
	line.name = "LaneRopes"
	line.multimesh = made
	line.material_override = _look
	line.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_pool.add_child(line)
	_drum = pivot(Vector3(0, 0.62, 0))
	var spin := pivot(Vector3.ZERO, _drum)
	spin.rotation.z = PI / 2.0
	cylinder(0.05, 1.2, Vector3.ZERO, "chrome", spin)
	for x: float in [-0.5, 0.5]:
		cylinder(0.33, 0.02, Vector3(0, x, 0), GymClub.COBALT, spin)
	_coil = cylinder(0.27, 0.96, Vector3.ZERO, "#dfe6ea r0.4", spin)
	for i: int in 6:
		var band := cylinder(0.273, 0.06, Vector3(0, -0.4 + i * 0.16, 0), GymClub.COBALT, _coil)
		band.name = "Band%d" % i
	tube([Vector3(0.6, 0, 0), Vector3(0.7, 0, 0), Vector3(0.7, 0.2, 0), Vector3(0.82, 0.2, 0)] as Array[Vector3], 0.012, "chrome", _drum)
	cylinder(0.022, 0.11, Vector3(0.86, 0.2, 0), GymClub.ORANGE, _drum).rotation.z = PI / 2.0
	_handle = handle("Wind in the lane ropes", Vector3(1.5, 0.95, 0.7), Vector3(0.05, 0.6, 0), _on_used)
	_out = 1.0 if _pool.settings.ropes else 0.0
	_pool.changed.connect(func(_what: StringName) -> void: _set_words())
	_set_words()
	_show()


func _set_words() -> void:
	_handle.prompt = "Wind in the lane ropes" if _pool.settings.ropes else "Draw out the lane ropes"


func _on_used(_player: Player) -> void:
	_pool.put(&"ropes", not _pool.settings.ropes)


func _process(delta: float) -> void:
	_look.set_shader_parameter(&"clock", _pool.clock)
	_look.set_shader_parameter(&"waves", _pool._waves)
	var goal := 1.0 if _pool.settings.ropes else 0.0
	if _out == goal:
		return
	var before := floori(_out * 6.0)
	_out = move_toward(_out, goal, delta / SECONDS)
	if floori(_out * 6.0) != before:
		sound("gym_pool_crank", Vector3(0, 0.6, 0), -8.0, randf_range(0.95, 1.05))
	_drum.rotation.x += delta * 7.0 * (1.0 if goal > 0.0 else -1.0)
	_show()


func _show() -> void:
	_look.set_shader_parameter(&"out_to", _out)
	var thick := lerpf(1.0, 0.3, _out)
	_coil.scale = Vector3(thick, 1.0, thick)
