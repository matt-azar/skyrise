extends Prop
## A brass desk lamp with a green glass shade and a pull chain.

var lit := true

var _light: OmniLight3D
var _shade: MeshInstance3D
var _bulb: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0.085, 0), Vector2(0.085, 0.012), Vector2(0.03, 0.028), Vector2(0.011, 0.04), Vector2(0.011, 0.3), Vector2(0, 0.3)], Vector3.ZERO, "museum_brass")
	tube([Vector3(0, 0.29, 0), Vector3(0, 0.35, -0.01), Vector3(0, 0.37, 0.03)], 0.008, "museum_brass")
	# Half a tube of green glass, open underneath, with brass ends and a knuckle.
	_shade = _half_tube(0.062, 0.052, 0.262, Vector3(0, 0.33, 0.05), "#1f6a48 r0.15 g0.9")
	for side: float in [-1.0, 1.0]:
		_half_tube(0.064, 0.0, 0.008, Vector3(side * 0.135, 0.33, 0.05), "museum_brass")
	rounded(Vector3(0.04, 0.02, 0.03), 0.008, Vector3(0, 0.392, 0.038), "museum_brass")
	_bulb = cylinder(0.014, 0.2, Vector3(0, 0.345, 0.05), "#ffe2a8 g3")
	_bulb.rotation.z = PI / 2.0
	tube([Vector3(0.09, 0.32, 0.09), Vector3(0.09, 0.22, 0.09)], 0.0022, "museum_brass")
	ball(0.007, Vector3(0.09, 0.216, 0.09), "museum_brass")
	_light = lamp(Vector3(0, 0.25, 0.08), Color(1.0, 0.82, 0.55), 0.9, 2.6)
	_handle = handle("", Vector3(0.3, 0.42, 0.22), Vector3(0, 0.21, 0.04), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.3, 0), -8.0)
		_switch(not lit))
	_switch(lit)


## Half a ring from side to side, or half a disc with no `inner`, `long` across.
func _half_tube(outer: float, inner: float, long: float, at: Vector3, material: String) -> MeshInstance3D:
	var outline := PackedVector2Array()
	for i: int in 13:
		outline.append(Vector2(cos(PI * i / 12.0) * outer, sin(PI * i / 12.0) * outer * 0.9))
	if inner > 0.0:
		for i: int in range(12, -1, -1):
			outline.append(Vector2(cos(PI * i / 12.0) * inner, sin(PI * i / 12.0) * inner * 0.9))
	var node := part(Shapes.prism(outline, long, Blocks.material(material)), at)
	node.rotation.y = PI / 2.0
	return node


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	lit = now
	_light.visible = now
	_bulb.visible = now
	_shade.mesh.surface_set_material(0, Blocks.material("#1f6a48 r0.15 g0.9" if now else "#12402c r0.15"))
	_handle.prompt = "Turn off lamp" if now else "Turn on lamp"
