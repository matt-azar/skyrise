extends Prop
## A steam pipe with a leak, and a petcock that lets out the rest.

const MOUTH := Vector3(0.54, 0.8, 0.2)

var open := false

var _cloud: MeshInstance3D
var _paint := ShaderMaterial.new()
var _hiss: AudioStreamPlayer3D
var _cock: Node3D
var _turn: Interactable


func _ready() -> void:
	remember()
	_paint.shader = load("res://game/props/jazz_club/alley/steam.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 2.5)
	quad.center_offset = Vector3(0, 1.25, 0)
	quad.material = _paint
	_cloud = part(quad, MOUTH)
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hiss = loop("loop_jazz_alley_steam", MOUTH, -22.0, 9.0)
	_hiss.autoplay = true
	_cock = pivot(Vector3(-0.2, 0.735, 0.08))
	cylinder(0.018, 0.03, Vector3.ZERO, "#b8924e r0.32 m0.9", _cock)
	rounded(Vector3(0.1, 0.014, 0.02), 0.006, Vector3(0, 0.022, 0), "#b8924e r0.32 m0.9", _cock)
	_turn = handle("", Vector3(0.24, 0.24, 0.24), Vector3(-0.2, 0.76, 0.1), func(_by: Player) -> void:
		_show(not open)
		sound("moby_hold_lid" if open else "click", Vector3(-0.2, 0.74, 0.1), -10.0, 1.6))
	_show(open, true)


func _show(now: bool, instant := false) -> void:
	open = now
	_turn.prompt = "Shut the petcock" if open else "Let off steam"
	_paint.set_shader_parameter(&"rush", 1.6 if open else 0.8)
	var strong := 0.85 if open else 0.42
	var loud := -7.0 if open else -22.0
	if instant:
		_paint.set_shader_parameter(&"strength", strong)
		_hiss.volume_db = loud
		_cock.rotation.y = PI / 2.0 if open else 0.0
		return
	var change := create_tween().set_parallel()
	change.tween_property(_paint, ^"shader_parameter/strength", strong, 0.6)
	change.tween_property(_hiss, ^"volume_db", loud, 0.4)
	change.tween_property(_cock, ^"rotation:y", PI / 2.0 if open else 0.0, 0.25)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	_show(bool(state), true)
