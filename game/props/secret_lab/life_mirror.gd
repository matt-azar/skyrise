extends LabLife
## A steel mirror in the habitat. Specimen 9 bows to it.

const MIDDLE := Vector3(0, 0.62, 0.021)

var _paint: ShaderMaterial


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = preload("life_mirror.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.56, 0.92)
	quad.material = _paint
	part(quad, MIDDLE)
	handle("Look in the mirror", Vector3(0.6, 0.95, 0.08), MIDDLE, func(_player: Player) -> void:
		noise("lab_life_glass_tap", MIDDLE, -20.0, 0.7)
		say("Moss, a tent, the lamp. It takes you a moment to notice what is missing."))
	every(0.5, func() -> void: set_process(away() < 7.0))


func _process(_delta: float) -> void:
	var guest := nine()
	if guest == null:
		return
	var local := to_local(guest.body.global_position) - Vector3(0, MIDDLE.y, MIDDLE.z)
	_paint.set_shader_parameter(&"guest", Vector3(local.x, local.y + 0.24 * guest.body.value(&"tall"), maxf(local.z, 0.05)))
	_paint.set_shader_parameter(&"there", 1.0 if local.z > 0.1 else 0.0)
	_paint.set_shader_parameter(&"flash", clampf(guest.body.value(&"flash"), 0.0, 1.0))
