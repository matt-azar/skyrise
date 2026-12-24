extends Prop
## A brass desk lamp with a green glass shade and a pull chain.

@export var lit := true

var _shade: MeshInstance3D
var _bulb: OmniLight3D
var _chain: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_shade = part(_make_shade(), Vector3(0, 0.37, 0))
	_chain = pivot(Vector3(0.09, 0.32, 0.03))
	cylinder(0.0014, 0.1, Vector3(0, -0.05, 0), "#c8a860 r0.3 m1", _chain)
	ball(0.005, Vector3(0, -0.102, 0), "#c8a860 r0.3 m1", _chain)
	_bulb = lamp(Vector3(0, 0.3, 0.02), Color("ffdca0"), 0.7, 2.4)
	_handle = handle("", Vector3(0.34, 0.42, 0.22), Vector3(0, 0.22, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.3, 0), -8.0, 1.2)
		var pull := create_tween()
		pull.tween_property(_chain, "position:y", 0.3, 0.07)
		pull.tween_property(_chain, "position:y", 0.32, 0.12)
		_switch(not lit))
	_switch(lit)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	lit = now
	_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"
	_bulb.visible = now
	(_shade.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#1f7a4c r0.12 g0.75" if now else "#123f2a r0.12"))


## A trough of glass, open underneath.
func _make_shade() -> Mesh:
	var outline := PackedVector2Array()
	for i: int in 13:
		var angle := PI * i / 12.0
		outline.append(Vector2(cos(angle) * 0.075, sin(angle) * 0.062 - 0.03))
	for i: int in 13:
		var angle := PI * (12 - i) / 12.0
		outline.append(Vector2(cos(angle) * 0.071, sin(angle) * 0.058 - 0.03))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(Shapes.prism(outline, 0.3, Blocks.material("#123f2a r0.12"))), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
	return tool.commit()
