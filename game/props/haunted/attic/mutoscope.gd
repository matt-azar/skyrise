class_name HauntedMutoscope
extends HauntedAtticProp
## An iron peep show. Hold the crank and the cards fall, eighteen to a scene.

const EYE := Vector3(0, 1.36, 0.58)
const FACE := Vector3(0, 1.34, 0.205)

var turned := 0.0

var _station: PropStation
var _view: SubViewport
var _card: HauntedMutoscopeCard
var _picture: MeshInstance3D
var _crank: Node3D
var _lit: StandardMaterial3D
var _told := false


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(HauntedMutoscopeCard.SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_card = HauntedMutoscopeCard.new()
	_view.add_child(_card)
	_lit = StandardMaterial3D.new()
	_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit.albedo_texture = _view.get_texture()
	_lit.albedo_color = Color(0.12, 0.1, 0.08)
	_picture = sheet(Vector2(0.2, 0.15), _lit, FACE)
	_crank = pivot(Vector3(0.24, 1.02, 0.02))
	tube([Vector3.ZERO, Vector3(0.05, 0, 0), Vector3(0.06, -0.12, 0)], 0.009, "haunted_brass", _crank)
	cylinder(0.014, 0.07, Vector3(0.095, -0.12, 0), "haunted_wood", _crank).rotation.z = PI / 2.0
	_station = station("Look into the machine", "[Space]  Turn the crank      [Esc]  Step back", Vector3(0.5, 0.5, 0.5), Vector3(0, 1.3, 0.12), EYE, FACE)
	_station.field_of_view = 34.0
	_station.began.connect(func() -> void:
		turned = 0.0
		_told = false
		_card.number = 0
		_lit.albedo_color = Color.WHITE
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		set_process(true)
		fact("haunted_attic_mutoscope"))
	_station.finished.connect(func() -> void:
		_lit.albedo_color = Color(0.12, 0.1, 0.08)
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false))
	set_process(false)


func _process(delta: float) -> void:
	if not _station.is_held():
		return
	var before := _card.number
	turned = minf(turned + delta * 6.5, HauntedMutoscopeCard.COUNT)
	_crank.rotation.x -= delta * 4.4
	if int(turned) == before:
		_picture.position.y = lerpf(_picture.position.y, FACE.y, 0.3)
		return
	_card.number = int(turned)
	_picture.position.y = FACE.y + 0.004
	sound("haunted_attic_flick", FACE, -16.0, randf_range(0.9, 1.1))
	if _card.number >= HauntedMutoscopeCard.COUNT and not _told:
		_told = true
		var at_home := house()
		if at_home != null and at_home.is_restless():
			sound("haunted_attic_breath", Vector3(0, 1.5, 1.6), -14.0)
			at_home.gutter(global_position, 5.0)
