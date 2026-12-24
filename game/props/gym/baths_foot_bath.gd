extends Prop
## A shallow tray to walk through. It splashes and rings.

const SIZE := Vector2(1.5, 0.9)

var _top: ShaderMaterial
var _stir := 0.0


func _ready() -> void:
	_top = GymBaths.shader("water", {"waves": GymBaths.picture("waves"), "churn": 0.5})
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	sheet.material = _top
	var node := part(sheet, Vector3(0, 0.03, 0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_process(false)
	var player := GymBaths.player_of(self)
	if player != null:
		player.stepped.connect(_stepped)


func _stepped(_speed: float) -> void:
	if not is_inside_tree():
		return
	var at := to_local(GymBaths.player_of(self).global_position)
	if absf(at.x) > SIZE.x / 2.0 or absf(at.z) > SIZE.y / 2.0 or at.y < -0.2 or at.y > 0.4:
		return
	sound("mop_dip", at, -11.0, randf_range(1.2, 1.5))
	_top.set_shader_parameter("body", Vector3(at.x, at.z, 1.0))
	_stir = 1.0
	set_process(true)


func _process(delta: float) -> void:
	_stir = maxf(_stir - delta * 0.6, 0.0)
	var body: Vector3 = _top.get_shader_parameter("body")
	_top.set_shader_parameter("body", Vector3(body.x, body.y, _stir))
	if _stir <= 0.0:
		set_process(false)
