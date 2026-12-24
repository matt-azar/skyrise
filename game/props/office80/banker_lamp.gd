extends Prop
## A brass lamp with a green glass shade and a chain that works.

@export var lit := true

var _light: OmniLight3D
var _chain: Node3D
var _glass: MeshInstance3D
var _inside: MeshInstance3D
var _bulb: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var head := pivot(Vector3(0, 0.33, 0.035))
	head.rotation.x = 0.12
	_glass = part(_shade(0.062, 0.068), Vector3.ZERO, head)
	_inside = part(_shade(0.0605, 0.0618), Vector3.ZERO, head)
	_bulb = part(Shapes.sphere(Vector3(0.09, 0.03, 0.03), null), Vector3(0, 0.012, 0), head)
	for side: float in [-1.0, 1.0]: # Glass ends, and brass caps on them.
		var end := part(Shapes.prism(_half(0.0, 0.0655), 0.003, null), Vector3(side * 0.1165, 0, 0), head)
		end.rotation.y = PI / 2.0
		end.material_override = null
		end.set_meta(&"glass", true)
		cylinder(0.006, 0.006, Vector3(side * 0.121, 0.022, 0), Office80Brandt.BRASS, head).rotation.z = PI / 2.0
	_chain = pivot(Vector3(0.05, 0.335, 0.075))
	for i: int in 14:
		ball(0.0021, Vector3(0, -0.004 - i * 0.0052, 0), Office80Brandt.BRASS, _chain)
	lathe([Vector2(0, 0), Vector2(0.004, 0.002), Vector2(0.0045, 0.008), Vector2(0.002, 0.014), Vector2(0, 0.015)], Vector3(0, -0.091, 0), Office80Brandt.BRASS, _chain)
	Office80Brandt.fuse(_chain)
	_light = lamp(Vector3(0, 0.29, 0.06), Color(1, 0.83, 0.55), 0.85, 2.6)
	_handle = handle("Pull the chain", Vector3(0.26, 0.2, 0.18), Vector3(0, 0.3, 0.04), func(_player: Player) -> void: _pull())
	_show(head)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show(_glass.get_parent() as Node3D)


func _pull() -> void:
	lit = not lit
	sound("office80_pull_chain", _chain.position, -8.0)
	var tug := create_tween()
	tug.tween_property(_chain, "position:y", 0.322, 0.07)
	tug.tween_callback(_show.bind(_glass.get_parent()))
	tug.tween_property(_chain, "position:y", 0.335, 0.12).set_trans(Tween.TRANS_BACK)


func _show(head: Node3D) -> void:
	_light.visible = lit
	var glass := Blocks.material("#1f8a50 r0.12 g0.42" if lit else "#0c4a2c r0.1")
	_glass.material_override = glass
	for node: Node in head.get_children():
		if node.has_meta(&"glass"):
			(node as MeshInstance3D).material_override = glass
	_inside.material_override = Blocks.material("#fff0d0 r0.6 g1.5" if lit else "#d8d8cc r0.5")
	_bulb.material_override = Blocks.material("#fff2d8 r0.6 g3" if lit else "#e8e6dc r0.4")


static func _half(inner: float, outer: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i: int in 17: # A trough, open below, with a slight lip.
		var angle := lerpf(-0.12, PI + 0.12, i / 16.0)
		outline.append(Vector2(cos(angle) * outer * 1.12, sin(angle) * outer))
	if inner > 0.0:
		for i: int in 17:
			var angle := lerpf(PI + 0.12, -0.12, i / 16.0)
			outline.append(Vector2(cos(angle) * inner * 1.12, sin(angle) * inner))
	return outline


func _shade(inner: float, outer: float) -> ArrayMesh:
	var mesh := Shapes.prism(_half(inner, outer), 0.23, null)
	var turned := SurfaceTool.new()
	turned.begin(Mesh.PRIMITIVE_TRIANGLES)
	turned.append_from(Shapes.loose(mesh), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
	return turned.commit()
