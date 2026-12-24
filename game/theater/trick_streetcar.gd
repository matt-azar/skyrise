class_name TrickStreetcar
extends TrickPuppet
## A little streetcar. It runs on the rails, until something picks it up.

var _model: Node3D
var _lit: MeshInstance3D
var _dark: MeshInstance3D
var _wheels: Array[Node3D] = []


func _init() -> void:
	title = "Streetcar"
	wide = 0.36
	bounds = Rect2(-1.0, -0.16, 2.0, 0.9)
	start = PackedFloat32Array([0.52, 0.42, -PI / 2.0, 0.0, 0.0, 0.0, 1.0, 0.0])
	moves = [
		{"name": "Lift", "from": 0.0, "to": 1.0, "by": 0.1}, {"name": "Tip", "from": -1.0, "to": 1.0, "by": 0.125},
		{"name": "Roll", "by": 0.125, "ahead": 0.03}, {"name": "Lights", "from": 0.0, "to": 1.0, "by": 1.0},
	]
	_dark = _shadow(Vector2(0.2, 0.42))
	_model = Node3D.new()
	add_child(_model)
	const BODY := "#7a2226"
	const CREAM := "#e6d8b2"
	const IRON := "#2a2725"
	var car := TrickModel.new()
	car.rounded(Vector3(0.105, 0.05, 0.33), 0.012, Vector3(0, 0.05, 0), BODY)
	car.box(Vector3(0.108, 0.004, 0.31), Vector3(0, 0.07, 0), "#c9994c", Vector3.ZERO, TrickModel.METAL)
	car.box(Vector3(0.1, 0.008, 0.312), Vector3(0, 0.12, 0), CREAM)
	car.rounded(Vector3(0.112, 0.016, 0.35), 0.0075, Vector3(0, 0.131, 0), "#4b4a45")
	car.rounded(Vector3(0.066, 0.018, 0.25), 0.007, Vector3(0, 0.146, 0), CREAM)
	for side: float in [-1.0, 1.0]:
		for i: int in 8:
			car.box(Vector3(0.005, 0.05, 0.007), Vector3(side * 0.05, 0.097, -0.152 + i * 0.0434), CREAM)
		for i: int in 3:
			car.box(Vector3(0.006, 0.05, 0.005), Vector3((i - 1) * 0.045, 0.097, side * 0.155), CREAM)
		car.box(Vector3(0.09, 0.012, 0.02), Vector3(0, 0.026, side * 0.168), IRON)
	car.box(Vector3(0.07, 0.022, 0.24), Vector3(0, 0.022, 0), IRON)
	car.bar(Vector3(0, 0.155, -0.02), Vector3(0, 0.235, -0.16), 0.004, IRON)
	car.rod(0.014, 0.004, Vector3(0, 0.236, -0.161), IRON, Vector3(0, 0, PI / 2.0))
	car.put(_model)
	for z: float in [-0.085, 0.085]:
		var axle := Node3D.new()
		axle.position = Vector3(0, 0.017, z)
		_model.add_child(axle)
		var wheels := TrickModel.new()
		for side: float in [-1.0, 1.0]:
			wheels.rod(0.034, 0.008, Vector3(side * 0.04, 0, 0), IRON, Vector3(0, 0, PI / 2.0), TrickModel.METAL)
			wheels.box(Vector3(0.0095, 0.026, 0.005), Vector3(side * 0.0405, 0, 0), "#8a8378")
		wheels.put(axle)
		_wheels.append(axle)
	var panes := TrickModel.new()
	panes.box(Vector3(0.092, 0.046, 0.3), Vector3(0, 0.097, 0), "#ffd9a0", Vector3.ZERO, TrickModel.GLOW)
	for side: float in [-1.0, 1.0]:
		panes.rod(0.02, 0.006, Vector3(0, 0.053, side * 0.166), "#fff0cc", Vector3(PI / 2.0, 0, 0), TrickModel.GLOW)
	_lit = panes.put(_model)
	var glass := TrickModel.new() # What is there with the lights off.
	glass.box(Vector3(0.091, 0.045, 0.299), Vector3(0, 0.097, 0), "#1a2024", Vector3.ZERO, TrickModel.METAL)
	glass.put(_model)
	pose(start)


func pose(values: PackedFloat32Array) -> void:
	position = Vector3(values[X], 0, values[Z])
	rotation.y = values[TURN]
	var tip := values[POSE + 1] * PI / 2.0
	var up := values[POSE] * 0.55
	# It tips over the wheels on one side and comes to rest on its flank.
	var edge := Vector3(signf(tip) * -0.052, 0, 0)
	_model.basis = Basis(Vector3.BACK, tip)
	_model.position = edge - _model.basis * edge + Vector3.UP * (up + 0.008)
	for axle: Node3D in _wheels:
		axle.rotation.x = values[POSE + 2] * TAU
	_lit.visible = values[POSE + 3] > 0.5
	_dark.transparency = lerpf(0.0, 0.75, values[POSE])
