extends Prop
## The small projector for home movies. It runs, but its film was taken out.

var _on := false
var _switch: Interactable
var _spools: Array[Node3D] = []
var _light: SpotLight3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	for id: String in ["feed", "takeup"]:
		_spools.append(find_child("filmstrip_projector_8mm_spool_" + id, true, false) as Node3D)
	for id: String in ["cable", "connector", "schuko"]: # Loose plugs that lead nowhere.
		(find_child("filmstrip_projector_8mm_" + id, true, false) as Node3D).hide()
	_switch = handle("Switch on", Vector3(0.26, 0.4, 0.4), Vector3(-0.02, 0.19, 0), func(_by: Player) -> void: _switch_to(not _on))
	_light = SpotLight3D.new()
	_light.position = Vector3(-0.055, 0.074, 0.19)
	_light.rotation.y = PI
	_light.spot_angle = 14.0
	_light.spot_range = 7.0
	_light.light_energy = 3.0
	_light.light_color = Color(1.0, 0.93, 0.78)
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.shadow_enabled = true
	_light.hide()
	add_child(_light)
	_hum = loop("loop_projector", Vector3(0, 0.1, 0), -16.0, 7.0)
	set_process(false)


func _switch_to(on: bool) -> void:
	_on = on
	_switch.prompt = "Switch off" if on else "Switch on"
	_light.visible = on
	sound("switch", Vector3(0, 0.1, 0), -10.0)
	if on:
		_hum.play()
	else:
		_hum.stop()
	set_process(on)


func _process(delta: float) -> void:
	for spool: Node3D in _spools:
		spool.rotate_object_local(Vector3.RIGHT, delta * 4.0)
	_light.light_energy = 3.0 * randf_range(0.85, 1.0)
