extends HospitalConsultingProp
## A linen curtain on a rail hung from the ceiling. Drawn, it covers the whole rail. The
## origin is the middle of the rail, and the cloth gathers at -X.

@export var long := 2.0
@export var drawn := false

const DROP := 1.86
const CLOTH := "#e9e5d8 r0.95"

var _cloth: MeshInstance3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var rail := BowlingAssembly.new()
	rail.cylinder(0.012, long, Vector3.ZERO, STEEL, Vector3(0, 0, 90), 12)
	for i: int in 2 + int(long > 1.8):
		var x := lerpf(-long / 2.0 + 0.04, long / 2.0 - 0.04, i / float(1 + int(long > 1.8)))
		rail.cylinder(0.008, 1.3, Vector3(x, 0.65, 0), STEEL, Vector3.ZERO, 10)
		rail.cylinder(0.035, 0.012, Vector3(x, 1.292, 0), STEEL, Vector3.ZERO, 16)
	part(rail.build(), Vector3.ZERO).visibility_range_end = 0.0
	_cloth = part(_pleats(), Vector3(-long / 2.0, 0, 0))
	_cloth.visibility_range_end = 0.0
	_cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # So thin that its own shadow speckles it.
	var rings := BowlingAssembly.new()
	var folds := int(long / 0.13)
	for i: int in folds + 1:
		rings.cylinder(0.02, 0.004, Vector3(minf(i * long / folds, long - 0.005), -0.012, 0), STEEL, Vector3(0, 0, 90), 14)
	part(rings.build(), Vector3.ZERO, _cloth)
	_handle = handle("", Vector3(0.5, 1.7, 0.16), Vector3.ZERO, func(_player: Player) -> void: draw(not drawn))
	draw(drawn, true)


## The cloth from its gathered end. The pleats are tight at the rings, and open out and
## wander as they fall, with cobalt stripes above an uneven hem.
func _pleats() -> ArrayMesh:
	var folds := int(long / 0.13)
	var columns := folds * 10
	var rows: Array[float] = [0.0, 0.06, 0.3, 0.7, 1.15, 1.5, 1.68, 1.68, 1.74, 1.74, 1.77, 1.77, 1.79, 1.79, DROP]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in rows.size():
		var fall := rows[row] / DROP
		for i: int in columns + 1:
			var along := i / float(columns)
			var out := lerpf(0.014, 0.042, sqrt(fall)) * sin(along * folds * TAU + fall * 1.1 * sin(along * 9.0)) * (0.8 + 0.3 * sin(along * 23.0))
			out += 0.03 * fall * sin(along * 7.0 + 0.6)
			var across := along * long + 0.018 * fall * sin(along * folds * TAU * 0.5 + 1.0)
			tool.set_color(Color("e9e5d8") if row not in [7, 8, 11, 12] else Color("24408f"))
			tool.add_vertex(Vector3(across, -0.03 - rows[row] - 0.012 * fall * sin(along * 13.0), out))
	for row: int in rows.size() - 1:
		if is_equal_approx(rows[row], rows[row + 1]): # Where the color changes
			continue
		for i: int in columns:
			var a := row * (columns + 1) + i
			for corner: int in [a, a + 1, a + columns + 1, a + 1, a + columns + 2, a + columns + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	var linen := StandardMaterial3D.new()
	linen.vertex_color_use_as_albedo = true
	linen.vertex_color_is_srgb = true
	linen.cull_mode = BaseMaterial3D.CULL_DISABLED
	linen.roughness = 0.95
	tool.set_material(linen)
	return tool.commit()


func draw(now: bool, instant := false) -> void:
	drawn = now
	_handle.prompt = "Open the curtain" if now else "Draw the curtain"
	var share := 1.0 if now else 0.22
	var folded := Vector3(share, 1, 1.0 if now else 1.7)
	_handle.position = Vector3(-long / 2.0 + clampf(long * share - 0.25, 0.2, long - 0.25), -0.95, 0)
	if _tween != null:
		_tween.kill()
	if instant:
		_cloth.scale = folded
		return
	sound("curtain", Vector3(0, -0.2, 0), -8.0, 1.1)
	_tween = create_tween()
	_tween.tween_property(_cloth, ^"scale", folded, 0.8).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	draw(bool(state), true)
