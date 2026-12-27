extends Prop
## Heavy curtains on a brass pole, to draw and to open.

const HIGH := 2.52
const WIDE := 0.8

static var _cloth: ArrayMesh

var drawn := false

var _panels: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var panel := pivot(Vector3(side * 0.8, 0.03, 0.07))
		var mesh := part(_pleats(), Vector3.ZERO, panel)
		mesh.scale.x = -side
		_panels.append(panel)
		_handles.append(handle("", Vector3(0.34, 1.6, 0.14), Vector3(side * 0.68, 1.3, 0.09), func(_by: Player) -> void: draw(not drawn)))
	draw(false, 0.0)


func draw(now: bool, seconds := 1.1) -> void:
	drawn = now
	for i: int in 2:
		_handles[i].prompt = "Open the curtains" if now else "Draw the curtains"
		var wide := 1.0 if now else 0.36
		if seconds > 0.0:
			create_tween().tween_property(_panels[i], ^"scale:x", wide, seconds).set_trans(Tween.TRANS_SINE)
		else:
			_panels[i].scale.x = wide
	if seconds > 0.0:
		sound("hotel_curtain", Vector3(0, 2.4, 0.1), -10.0)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	draw(bool(state), 0.0)


## A sheet in folds, from its hanging edge at x = 0 toward +x.
static func _pleats() -> ArrayMesh:
	if _cloth != null:
		return _cloth
	var outline := PackedVector2Array()
	for i: int in 49:
		outline.append(Vector2(WIDE * i / 48.0, 0.034 * sin(i * TAU / 8.0) + 0.008 * sin(i * 1.3)))
	for i: int in range(48, -1, -1):
		outline.append(outline[i] + Vector2(0, -0.008))
	var made := HauntedShapes.prism(outline, HIGH, Blocks.material("haunted_velvet_plum"))
	var tool := SurfaceTool.new() # Stand it up.
	tool.append_from(Shapes.loose(made), 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, HIGH / 2.0, 0)))
	tool.set_material(Blocks.material("haunted_velvet_plum"))
	_cloth = tool.commit()
	return _cloth
