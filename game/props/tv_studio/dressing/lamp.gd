extends Prop
## A warm lamp with a pull chain: a floor lamp, a table lamp, or a ball on a stem.

@export_enum("floor", "table") var style := "floor"
@export var lit := true
@export var tint := "#e2d0a8"
@export var base := "#b08a45 r0.3 m1"
@export var strength := 1.6

var _paint := StandardMaterial3D.new()
var _light: OmniLight3D
var _handle: Interactable
var _chain: Node3D


func _ready() -> void:
	remember()
	var top := 1.5 if style == "floor" else 0.34
	var wide := 0.21 if style == "floor" else 0.15
	if style == "floor":
		lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.152, 0.012), Vector2(0.05, 0.03), Vector2(0.014, 0.05), Vector2(0.012, 0.9), Vector2(0.02, 0.92), Vector2(0.012, 0.95), Vector2(0.01, top)], Vector3.ZERO, base)
		var body := CollisionShape3D.new()
		var post := BoxShape3D.new()
		post.size = Vector3(0.1, 1.6, 0.1)
		body.shape = post
		body.position.y = 0.8
		add_child(body)
	else:
		lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.072, 0.014), Vector2(0.035, 0.03), Vector2(0.07, 0.09), Vector2(0.078, 0.14), Vector2(0.055, 0.2), Vector2(0.016, 0.24), Vector2(0.01, top)], Vector3.ZERO, base)
	_paint.albedo_color = Color(tint)
	_paint.roughness = 0.95
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.emission = Color(tint) * Color("#ffc888")
	_paint.emission_energy_multiplier = 1.15
	var cone := CylinderMesh.new()
	cone.top_radius = wide * 0.62
	cone.bottom_radius = wide
	cone.height = wide * 1.25
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _paint
	var shade := part(cone, Vector3(0, top + 0.05, 0))
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 2:
		var hoop := TorusMesh.new()
		var far := wide if i == 0 else wide * 0.62
		hoop.inner_radius = far - 0.003
		hoop.outer_radius = far + 0.003
		hoop.material = Blocks.material(base)
		part(hoop, Vector3(0, top + 0.05 + (i - 0.5) * wide * 1.25, 0))
	_chain = pivot(Vector3(0.05, top - 0.02, 0.05))
	tube([Vector3.ZERO, Vector3(0, -0.12, 0)], 0.0015, "#b08a45 r0.3 m1", _chain)
	ball(0.006, Vector3(0, -0.125, 0), "#b08a45 r0.3 m1", _chain)
	TvWeld.all(self)
	_light = lamp(Vector3(0, top + 0.02, 0), Color("#ffc888"), strength, 4.6 if style == "floor" else 3.4)
	_handle = handle("", Vector3(wide * 2.1, 0.44, wide * 2.1), Vector3(0, top - 0.02, 0), func(_player: Player) -> void:
		lit = not lit
		sound("switch", _light.position, -9.0, 1.15)
		var pull := create_tween()
		pull.tween_property(_chain, "position:y", top - 0.05, 0.07)
		pull.tween_property(_chain, "position:y", top - 0.02, 0.2)
		_show())
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	_light.visible = lit
	_paint.emission_enabled = lit
	_handle.prompt = "Turn off the lamp" if lit else "Turn on the lamp"
