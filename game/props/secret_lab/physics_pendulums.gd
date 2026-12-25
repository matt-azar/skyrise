extends Prop
## Twelve pendulums of different lengths, let go together. In one minute the longest
## swings 40 times and each next one once more, so they fall out of step into waves,
## and come together again when the minute is over.

const COUNT := 12
const MINUTE := 60.0
const FEWEST := 40
const BAR := 0.66
const WIDE := 0.92
const SWING := 0.42 # Radians.
const TIRES := 190.0 # Seconds for the swing to fall to a third.

var _balls: MultiMesh
var _strings: MultiMesh
var _since := -1.0
var _held := 0.0
var _use: Interactable
var _together := 0


func _ready() -> void:
	_strings = _many(_string_mesh(), "#d8d2c0 r0.9")
	_balls = _many(Shapes.sphere(Vector3.ONE * 0.044, null, 16), "#b9bcbd r0.15 m1")
	_use = handle("Let the pendulums go", Vector3(1.0, 0.66, 0.34), Vector3(0, 0.36, 0), func(_by: Player) -> void:
		if _since < 0.0:
			_since = 0.0
			_together = 0
			_use.prompt = "Catch the pendulums"
			sound("lab_physics_release", Vector3(0, 0.3, 0), -6.0)
		else:
			_catch()
		set_process(true))
	_show()
	set_process(false)


func _string_mesh() -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0009
	mesh.bottom_radius = 0.0009
	mesh.height = 1.0
	mesh.radial_segments = 4
	mesh.rings = 0
	return mesh


func _many(mesh: Mesh, paint: String) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = mesh
	made.instance_count = COUNT
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = made
	holder.material_override = Blocks.material(paint)
	holder.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	holder.visibility_range_end = 14.0
	add_child(holder)
	return made


static func beat(i: int) -> float:
	return TAU * (FEWEST + i) / MINUTE


## How far one is out, in radians.
func angle_of(i: int) -> float:
	if _since < 0.0:
		return SWING * _held
	return SWING * cos(beat(i) * _since) * exp(-_since / TIRES) * _held


func _catch() -> void:
	_since = -1.0
	_held = 0.0
	_use.prompt = "Let the pendulums go"
	sound("lab_physics_clink", Vector3(0, 0.3, 0), -14.0)


func _process(delta: float) -> void:
	if _since < 0.0: # Drawn back, ready.
		_held = move_toward(_held, 1.0, delta * 1.6)
		if _held == 1.0:
			set_process(false)
	else:
		_held = 1.0
		_since += delta
		if floori(_since / MINUTE) > _together:
			_together += 1
			sound("lab_physics_tick", Vector3(0, 0.3, 0), -12.0)
		if not LabPhysicsKit.is_near(self, 10.0) or _since > MINUTE * 6.0:
			_catch()
	_show()


func _show() -> void:
	for i: int in COUNT:
		var long := 9.81 / pow(beat(i), 2.0)
		var hang := Vector3((float(i) / (COUNT - 1) - 0.5) * WIDE, BAR, 0)
		var way := Vector3(0, -cos(angle_of(i)), sin(angle_of(i)))
		_balls.set_instance_transform(i, Transform3D(Basis.IDENTITY, hang + way * long))
		_strings.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -angle_of(i)) * Basis.from_scale(Vector3(1, long, 1)), hang + way * long / 2.0))
