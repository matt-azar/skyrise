class_name LabLifeSun
extends LabLife
## A portable sun: a heat lamp on a stand in the habitat, with a cord to pull.
## Specimen 9 lies down in it.

const HEAD := Vector3(0, 1.72, 0)

var is_on := false

var _light: SpotLight3D
var _bulb: MeshInstance3D
var _cord: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var head := pivot(HEAD)
	head.rotation = Vector3(deg_to_rad(38), deg_to_rad(-42), 0)
	lathe([Vector2(0.19, -0.05), Vector2(0.205, -0.055), Vector2(0.205, -0.045), Vector2(0.155, 0.035), Vector2(0.08, 0.095), Vector2(0.05, 0.12), Vector2(0, 0.122)], Vector3.ZERO, "#e4dfcd r0.4", head)
	_bulb = ball(0.07, Vector3(0, -0.005, 0), "#efe8d4 r0.4", head)
	_light = SpotLight3D.new()
	_light.light_color = Color("ffcf8e")
	_light.light_energy = 5.0
	_light.spot_range = 3.4
	_light.spot_angle = 44.0
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.rotation.x = -PI / 2.0
	_light.position.y = -0.05
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 14.0
	head.add_child(_light)
	_cord = pivot(HEAD + Vector3(-0.12, -0.12, 0.1))
	tube([Vector3.ZERO, Vector3(0, -0.42, 0)], 0.0025, "#e6dfc9 r0.9", _cord)
	ball(0.014, Vector3(0, -0.43, 0), "#b78a55 r0.6", _cord)
	_handle = handle("", Vector3(0.24, 0.5, 0.24), _cord.position + Vector3(0, -0.28, 0), func(_player: Player) -> void:
		var tween := create_tween()
		tween.tween_property(_cord, ^"position:y", _cord.position.y - 0.05, 0.08)
		tween.tween_property(_cord, ^"position:y", HEAD.y - 0.12, 0.3).set_trans(Tween.TRANS_BACK)
		noise("click", _cord.position, -8.0, 0.8, 1.0)
		_show(not is_on))
	_show(false)
	FloorManager.when_complete(func() -> void: _show(is_on))


func _show(now: bool) -> void:
	is_on = now
	_light.visible = now
	_bulb.set_surface_override_material(0, Blocks.material("#ffdca0 g4" if now else "#efe8d4 r0.4"))
	_handle.prompt = "Turn off the sun lamp" if now else "Turn on the sun lamp"
	if nine() != null:
		nine().sun_is_on = now


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_show(bool(state))
