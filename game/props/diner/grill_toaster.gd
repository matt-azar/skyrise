class_name DinerGrillToaster
extends Node3D
## A chrome toaster for two slices. Its origin is on the counter, and its lever is at the front.

signal popped

const SECONDS := 8.0
const RISE := 0.052

## Each slice is {"kind": "bread", "top", "bottom"}.
var slices: Array[Dictionary] = []
var down := false
var left := 0.0

var _nodes: Array[Node3D] = []
var _lever: Node3D
var _glow: MeshInstance3D


func _init() -> void:
	name = "Toaster"
	var body := BowlingAssembly.new()
	const SHINE := "#c9cdd0 r0.16 m0.95"
	const BLACK := "#17191d r0.4"
	body.rounded(Vector3(0.17, 0.15, 0.25), 0.045, Vector3(0, 0.095, 0), SHINE)
	body.rounded(Vector3(0.18, 0.03, 0.26), 0.012, Vector3(0, 0.02, 0), BLACK)
	for x: float in [-0.036, 0.036]:
		body.box(Vector3(0.03, 0.002, 0.13), Vector3(x, 0.1705, -0.01), "#0c0b0b r0.9")
		body.box(Vector3(0.003, 0.004, 0.134), Vector3(x - 0.016, 0.171, -0.01), SHINE)
		body.box(Vector3(0.003, 0.004, 0.134), Vector3(x + 0.016, 0.171, -0.01), SHINE)
	for i: int in 3: # Speed lines
		for side: float in [-1.0, 1.0]:
			body.box(Vector3(0.003, 0.005, 0.15 - i * 0.03), Vector3(side * 0.0855, 0.075 + i * 0.018, 0.015 * i), "#8f979b r0.3 m0.9")
	for side: float in [-1.0, 1.0]:
		body.rounded(Vector3(0.02, 0.018, 0.09), 0.007, Vector3(side * 0.095, 0.105, 0), BLACK)
	body.box(Vector3(0.008, 0.085, 0.004), Vector3(0, 0.1, 0.1255), BLACK)
	var still := MeshInstance3D.new()
	still.name = "Body"
	still.mesh = body.build()
	still.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(still)
	_lever = Node3D.new()
	_lever.position = Vector3(0, 0.135, 0.135)
	add_child(_lever)
	var knob := MeshInstance3D.new()
	knob.mesh = Blocks.rounded_mesh(Vector3(0.04, 0.014, 0.022), 0.006, BLACK)
	knob.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_lever.add_child(knob)
	_glow = MeshInstance3D.new()
	_glow.mesh = Blocks.box_mesh(Vector3(0.1, 0.001, 0.12), "#ff5a18 r1 g2.2")
	_glow.position = Vector3(0, 0.1715, -0.01)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.scale = Vector3(0.9, 1, 0.9)
	_glow.hide()
	add_child(_glow)


func put(slice: Dictionary) -> bool:
	if down or slices.size() >= 2:
		return false
	slices.append({"kind": "bread", "top": float(slice.get("top", 0.0)), "bottom": float(slice.get("bottom", 0.0))})
	show_all()
	return true


func push() -> void:
	down = true
	left = SECONDS
	create_tween().tween_property(_lever, "position:y", 0.075, 0.12)
	show_all()


func cook(delta: float) -> void:
	if not down:
		return
	left -= delta
	for slice: Dictionary in slices:
		slice.top = minf(float(slice.top) + delta / SECONDS * 1.05, 2.6)
		slice.bottom = minf(float(slice.bottom) + delta / SECONDS * 1.05, 2.6)
	if left <= 0.0:
		down = false
		_lever.position.y = 0.135
		show_all()
		for node: Node3D in _nodes:
			node.position.y += 0.05
			create_tween().tween_property(node, "position:y", node.position.y - 0.05, 0.16).set_ease(Tween.EASE_IN)
		popped.emit()


func take() -> Dictionary:
	var gone: Dictionary = slices.pop_back()
	show_all()
	return gone


func show_all() -> void:
	for node: Node3D in _nodes:
		node.queue_free()
	_nodes.clear()
	_glow.visible = down
	for i: int in slices.size():
		var node := Node3D.new()
		add_child(node)
		_nodes.append(node)
		var slice := MeshInstance3D.new()
		slice.mesh = DinerGrillFood.piece("bread")
		slice.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		slice.set_instance_shader_parameter(&"done", Vector2(float(slices[i].top), float(slices[i].bottom)))
		node.add_child(slice)
		node.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, PI / 2.0), Vector3(-0.03 if i == 0 else 0.042, 0.122 + (0.0 if down else RISE), -0.01))


func capture() -> Dictionary:
	return {"slices": slices.duplicate(true), "down": down, "left": left}


func restore(state: Dictionary) -> void:
	slices.clear()
	for slice: Dictionary in state.get("slices", []):
		slices.append(slice.duplicate())
	down = bool(state.get("down", false))
	left = float(state.get("left", 0.0))
	_lever.position.y = 0.075 if down else 0.135
	show_all()
