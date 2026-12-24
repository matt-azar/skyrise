extends Prop
## A plaster field jacket on a trolley. The top half lifts away on a chain hoist.

var up := false

var _lid: Node3D
var _chain: MeshInstance3D
var _handle: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.86, 0))
	part(_shell(), Vector3.ZERO, _lid)
	for x: float in [-0.45, 0.45]:
		tube([Vector3(x, 0.05, -0.42), Vector3(x, 0.4, -0.24), Vector3(x, 0.47, 0), Vector3(x, 0.4, 0.24), Vector3(x, 0.05, 0.42)], 0.014, "#a8925e r0.95", _lid)
		tube([Vector3(x, 0.46, 0), Vector3(0, 0.75, 0)], 0.008, "#a8925e r0.95", _lid)
	tube([Vector3(0, 0.73, 0), Vector3(0.03, 0.77, 0), Vector3(0, 0.81, 0), Vector3(-0.02, 0.79, 0)], 0.009, "#6a3a22 r0.5 m1", _lid)
	words("W.1958.113\nLEFT FEMUR\nTHIS SIDE UP", 0.05, Vector3(0.05, 0.3, 0.375), Color("4a2a26"), "hand", _lid).rotation_degrees.x = -40.0
	_chain = cylinder(0.008, 1.0, Vector3.ZERO, "#4a4a48 r0.5 m1")
	_handle = handle("", Vector3(1.7, 0.75, 0.9), Vector3(0, 1.0, 0), func(_player: Player) -> void: _lift(not up))
	_set_height(0.0)
	_lift(false, true)


func capture() -> Variant:
	return up


func restore(state: Variant) -> void:
	_lift(bool(state), true)


func _lift(now: bool, instant := false) -> void:
	if _busy:
		return
	up = now
	_handle.prompt = "Lower the jacket" if now else "Raise the jacket"
	var to := 0.85 if now else 0.0
	if instant:
		_set_height(to)
		return
	_busy = true
	sound("museum_lab_hoist", Vector3(0, 2.4, 0), -6.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(_set_height, 0.85 - to, to, 2.6)
	await tween.finished
	_busy = false
	if now:
		Captions.say(self, "The thigh bone of a duckbilled dinosaur, with some rock still around it.")


func _set_height(height: float) -> void:
	_lid.position.y = 0.86 + height
	var hook := _lid.position.y + 0.8
	var top := 3.3
	_chain.scale.y = top - hook
	_chain.position.y = (top + hook) / 2.0


## Half of a lumpy plaster cocoon, open below.
func _shell() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 34
	const AROUND := 18
	for layer: int in 2:
		var shrink := 1.0 if layer == 0 else 0.93
		for i: int in ACROSS + 1:
			for j: int in AROUND + 1:
				var u := float(i) / ACROSS * 2.0 - 1.0
				var turn := PI * j / AROUND
				var swell := pow(1.0 - pow(absf(u), 3.2), 0.5) * (0.95 + 0.035 * sin(i * 0.9) * sin(j * 1.1) + 0.012 * sin(i * 2.1 + j * 1.7))
				tool.set_smooth_group(layer)
				tool.add_vertex(Vector3(u * 0.86 * shrink, sin(turn) * 0.43 * swell * shrink, cos(turn) * 0.43 * swell * shrink))
		var first := layer * (ACROSS + 1) * (AROUND + 1)
		for i: int in ACROSS:
			for j: int in AROUND:
				var a := first + i * (AROUND + 1) + j
				var b := a + AROUND + 1
				var quad := PackedInt32Array([a, a + 1, b, b, a + 1, b + 1] if layer == 0 else [a, b, a + 1, b, b + 1, a + 1])
				for index: int in quad:
					tool.add_index(index)
	tool.generate_normals()
	tool.set_material(Blocks.material("#d9d2c0 r0.95"))
	return tool.commit()
