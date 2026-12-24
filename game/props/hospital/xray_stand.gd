extends HospitalXrayProp
## The upright plate, for a picture of the visitor's own chest. The tube swings round to it.

const PLATE := Vector3(0, 1.34, 0.075)

var _station: PropStation
var _slot: Interactable
var _shadow: MeshInstance3D
var _glow: MeshInstance3D
var _machine: HospitalXrayMachine


func _ready() -> void:
	_station = station("Stand against the plate", "", Vector3(0.56, 0.62, 0.12), PLATE, Vector3(0.0, 1.46, 1.02), PLATE)
	_station.field_of_view = 52.0
	_station.began.connect(_stand_up)
	_station.finished.connect(_step_back)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if _machine != null and (event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact")):
			_machine.pull_cord(_station))
	_slot = handle("Take the cassette out", Vector3(0.36, 0.14, 0.14), Vector3(0, 0.87, 0.08), func(player: Player) -> void:
		if _machine != null:
			_machine.swap_cassette("stand", player)
			hands_changed())
	_shadow = film_shadow("chest", 0.44, self)
	_shadow.position = PLATE + Vector3(0, 0, 0.004)
	_shadow.visible = false
	_glow = film_glow("chest", 0.44, self)
	_glow.position = PLATE + Vector3(0, 0, 0.012)
	_glow.visible = false
	FloorManager.when_complete(func() -> void:
		_machine = HospitalXrayMachine.near(self)
		if _machine != null:
			_machine.began.connect(_begin)
			_machine.ended.connect(func(_subject: String) -> void: _fade())
			_machine.changed.connect(hands_changed)
		watch_hands())


func hands_changed() -> void:
	if _machine != null:
		_slot.prompt = _machine.slot_prompt("stand")


func _stand_up() -> void:
	if _machine == null:
		return
	_machine.swing("stand")
	_machine.visitors["stand"] = "chest"
	_shadow.visible = true
	_station.say_hint("[E]  Pull the cord, and breathe in     " + ("" if _machine.cassettes.stand != null else "There is no cassette in the stand     ") + "%d kV, %d mA, %s s" % [_machine.KV[_machine.kv], _machine.MA[_machine.ma], str(_machine.SECONDS[_machine.seconds])])


func _step_back() -> void:
	_shadow.visible = false
	if _machine != null:
		_machine.visitors.erase("stand")


func _begin() -> void:
	if _machine.target != "stand":
		return
	await get_tree().create_timer(1.15, false).timeout
	var glass := (_glow.mesh as QuadMesh).material as ShaderMaterial
	glass.set_shader_parameter(&"tau", HospitalXrayFilm.texture(_machine.subject()))
	glass.set_shader_parameter(&"level", 0.9)
	_glow.visible = true


func _fade() -> void:
	if not _glow.visible:
		return
	var glass := (_glow.mesh as QuadMesh).material as ShaderMaterial
	var tween := create_tween()
	tween.tween_property(glass, "shader_parameter/level", 0.0, 1.2)
	tween.tween_callback(func() -> void: _glow.visible = false)
