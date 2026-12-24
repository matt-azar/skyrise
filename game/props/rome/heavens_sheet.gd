class_name RomeHeavensSheet
extends Prop
## The thunder sheet: copper off somebody's roof, hung by its top edge.

var shaken := 0.0
var times := 0

var _paint: ShaderMaterial


func _enter_tree() -> void:
	add_to_group(&"rome_heavens_sheet")


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/rome/heavens_sheet.gdshader") as Shader
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = Vector2(1.05, 1.9)
	mesh.subdivide_width = 6
	mesh.subdivide_depth = 26
	mesh.material = _paint
	part(mesh, Vector3(0, 1.55, 0), self)
	handle("Shake the thunder sheet", Vector3(1.05, 1.5, 0.2), Vector3(0, 1.3, 0), func(_player: Player) -> void: work())
	set_process(false)


func work(_now := true, _kept := true) -> void:
	times += 1
	shaken = 1.0
	sound("rome_heavens_sheet", Vector3(0, 1.4, 0), 0.0, randf_range(0.92, 1.08))
	set_process(true)


func _process(delta: float) -> void:
	shaken = maxf(shaken - delta / 2.6, 0.0)
	_paint.set_shader_parameter(&"shake", shaken * shaken)
	if shaken <= 0.0:
		set_process(false)
