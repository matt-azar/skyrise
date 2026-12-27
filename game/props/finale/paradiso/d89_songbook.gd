class_name D89Songbook
extends Prop
## A troubadour's songbook. Whatever is played on the great instrument is written in it, in the
## colors of the notes. "Read" opens the canto where the third heaven is sung to.

const PAGE := "res://art/pictures/finale/d89_page.webp"
const LEAN := 0.62

var _open: Node3D
var _marks: MultiMesh
var _written := 0


func prepare() -> void:
	FinalePoem.warm()


func _ready() -> void:
	add_to_group(&"d89_listeners")
	var hall := D89Hall.of(self)
	var copper := hall.metal()
	part(D89Hall.mesh("d89_things", "plinth"), Vector3.ZERO).material_override = copper
	_open = pivot(Vector3(0, 1.13, 0.02))
	_open.rotation.x = LEAN
	_open.scale = Vector3.ONE * 1.35
	part(D89Hall.mesh("d89_things", "cover"), Vector3.ZERO, _open).material_override = hall.metal(Color("#a8303c"))
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://game/props/finale/paradiso/d89_page.gdshader")
	paper.set_shader_parameter(&"page", load(PAGE))
	part(D89Hall.mesh("d89_things", "page"), Vector3.ZERO, _open).material_override = paper
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.7, 1.2, 0.6)
	solid.shape = shape
	solid.position.y = 0.6
	add_child(solid)
	handle("Read", Vector3(0.95, 0.5, 0.75), Vector3(0, 1.25, 0.05), func(player: Player) -> void: FinalePoem.open(player, "paradiso", 8, 37))
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_colors = true
	var ink := QuadMesh.new()
	ink.size = Vector2(0.0115, 0.0115)
	ink.orientation = PlaneMesh.FACE_Y
	_marks.mesh = ink
	_marks.instance_count = D89Strings.NOTES
	_marks.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _marks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	node.material_override = paint
	_open.add_child(node)
	for note: int in Facts.value(D89Strings.FOUND, []) as Array:
		heard(note)
	if _written == 0 and Finale.act_is_done(89):
		for note: int in D89Strings.TUNE:
			heard(note)


## Writes a note on the right page: two staves of six.
func heard(string: int) -> void:
	if _written >= D89Strings.NOTES:
		return
	var column := _written % 6
	var staff := _written / 6
	var x := 0.052 + column * 0.0385
	var z := (0.0 if staff == 0 else 0.103) + 0.0 - (string / 12.0 - 0.5) * 0.056
	var lift := 0.05 * pow(absf(sin(clampf(x / 0.3 * 1.15, 0.0, 1.0) * PI)), 0.7) * (1.0 - 0.4 * x / 0.3) + 0.0155
	_marks.set_instance_transform(_written, Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(x, lift, z)))
	_marks.set_instance_color(_written, D89Strings.HUES[string].darkened(0.25))
	_written += 1
	_marks.visible_instance_count = _written
