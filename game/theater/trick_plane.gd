class_name TrickPlane
extends TrickPuppet
## A tin biplane on a wire.

const LOW := 0.12
const HIGH := 0.95
const BAR := 1.45 # Height of the rail its wire hangs from, over the table.

var _model: Node3D
var _propeller: Node3D
var _wire: MeshInstance3D
var _dark: MeshInstance3D


func _init() -> void:
	title = "Airplane"
	wide = 0.34
	bounds = Rect2(-0.95, -0.2, 1.9, 1.0)
	start = PackedFloat32Array([-0.62, 0.28, 1.35, 0.62, 0.0, 0.0, 0.0, 0.0])
	moves = [
		{"name": "Height", "from": 0.0, "to": 1.0, "by": 0.05}, {"name": "Bank", "from": -1.0, "to": 1.0, "by": 0.25},
		{"name": "Fly", "by": 0.125, "ahead": 0.045}, {"name": "Nose", "from": -1.0, "to": 1.0, "by": 0.25},
	]
	_dark = _shadow(Vector2(0.4, 0.3))
	_model = Node3D.new()
	add_child(_model)
	var tin := TrickModel.new()
	const RED := "#9c2b24"
	const CREAM := "#e9dcb8"
	const STEEL := "#8b8d8c"
	tin.lathe([Vector2(0, -0.13), Vector2(0.008, -0.128), Vector2(0.02, -0.06), Vector2(0.027, 0.02), Vector2(0.029, 0.075), Vector2(0.024, 0.09), Vector2(0, 0.092)],
			Vector3.ZERO, RED, Vector3(PI / 2.0, 0, 0), TrickModel.METAL)
	tin.rounded(Vector3(0.36, 0.006, 0.062), 0.003, Vector3(0, 0.042, 0.035), CREAM)
	tin.rounded(Vector3(0.32, 0.006, 0.058), 0.003, Vector3(0, -0.018, 0.028), CREAM)
	for side: float in [-1.0, 1.0]:
		for z: float in [0.012, 0.05]:
			tin.bar(Vector3(side * 0.13, -0.018, z), Vector3(side * 0.13, 0.042, z), 0.004, STEEL)
			tin.bar(Vector3(side * 0.018, 0.015, z), Vector3(side * 0.028, 0.042, z), 0.004, STEEL)
		tin.bar(Vector3(side * 0.02, -0.02, 0.05), Vector3(side * 0.035, -0.052, 0.055), 0.005, STEEL)
		tin.rod(0.03, 0.009, Vector3(side * 0.038, -0.054, 0.055), "#1d1a18", Vector3(0, 0, PI / 2.0))
		tin.rod(0.035, 0.0075, Vector3(side * 0.13, 0.0425, 0.035), RED)
		tin.rod(0.015, 0.0085, Vector3(side * 0.13, 0.0427, 0.035), CREAM)
	tin.bar(Vector3(-0.038, -0.054, 0.055), Vector3(0.038, -0.054, 0.055), 0.004, STEEL)
	tin.rounded(Vector3(0.11, 0.005, 0.036), 0.0025, Vector3(0, 0.004, -0.112), CREAM)
	tin.rounded(Vector3(0.005, 0.05, 0.036), 0.0025, Vector3(0, 0.026, -0.114), RED)
	tin.ball(Vector3(0.024, 0.026, 0.026), Vector3(0, 0.033, -0.012), "#5a4634") # A pilot, all goggles.
	tin.box(Vector3(0.02, 0.006, 0.004), Vector3(0, 0.036, 0.001), "#d9e2dd")
	tin.put(_model)
	_propeller = Node3D.new()
	_propeller.position = Vector3(0, 0, 0.096)
	_model.add_child(_propeller)
	var blades := TrickModel.new()
	blades.rounded(Vector3(0.012, 0.11, 0.004), 0.002, Vector3.ZERO, "#6b4a2d")
	blades.ball(Vector3(0.018, 0.018, 0.018), Vector3.ZERO, STEEL, Vector3.ZERO, TrickModel.METAL)
	blades.put(_propeller)
	var line := CylinderMesh.new()
	line.top_radius = 0.0011
	line.bottom_radius = 0.0011
	line.height = 1.0
	line.radial_segments = 5
	line.rings = 0
	line.material = Blocks.material("#77756f r0.5")
	_wire = Blocks.add_mesh(self, "Wire", line, Vector3.ZERO)
	_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose(start)


func pose(values: PackedFloat32Array) -> void:
	var up := lerpf(LOW, HIGH, values[POSE])
	position = Vector3(values[X], 0, values[Z])
	rotation.y = values[TURN]
	_model.position.y = up
	_model.rotation = Vector3(-values[POSE + 3] * 0.6, 0, -values[POSE + 1] * 0.7)
	_propeller.rotation.z = values[POSE + 2] * TAU * 3.0 + 0.5
	_dark.scale = Vector3.ONE * lerpf(0.8, 1.2, values[POSE])
	_dark.transparency = lerpf(0.1, 0.65, values[POSE])
	var low := up + 0.045
	_wire.position.y = (BAR + low) / 2.0
	_wire.scale.y = BAR - low
