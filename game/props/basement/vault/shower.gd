extends Prop
## A decontamination shower: pull the chain and stand under it.

var running := false

var _water: MultiMeshInstance3D
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _time := 0.0


func _ready() -> void:
	tube([Vector3(0, 0.9, 0.03), Vector3(0, 2.18, 0.03), Vector3(0, 2.28, 0.1), Vector3(0, 2.28, 0.42), Vector3(0, 2.2, 0.48)], 0.014, "chrome")
	lathe([Vector2(0, 0.0), Vector2(0.1, 0.0), Vector2(0.1, 0.01), Vector2(0.03, 0.05), Vector2(0.02, 0.09)], Vector3(0, 2.1, 0.48), "chrome")
	cylinder(0.035, 0.03, Vector3(0, 1.1, 0.05), "#c23a2c r0.4").rotation.x = PI / 2.0
	cylinder(0.09, 0.006, Vector3(0, 0.004, 0.5), "metal_dark")
	tube([Vector3(0.12, 2.26, 0.3), Vector3(0.12, 1.55, 0.3)], 0.003, "chrome")
	BarMesh.merge(self)
	cylinder(0.016, 0.05, Vector3(0.12, 1.53, 0.3), "#e2b834 r0.4")
	_water = MultiMeshInstance3D.new()
	_water.multimesh = MultiMesh.new()
	_water.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_water.multimesh.mesh = Blocks.box_mesh(Vector3(0.004, 0.16, 0.004), "#dcecf4 r0.05 a0.4")
	_water.multimesh.instance_count = 90
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.hide()
	add_child(_water)
	_hiss = loop("loop_vault_shower", Vector3(0, 1.4, 0.4), -6.0, 16.0)
	_handle = handle("Pull the chain", Vector3(0.36, 1.5, 0.4), Vector3(0.0, 1.55, 0.25), func(_player: Player) -> void: _run(not running))
	set_process(false)


func _run(now: bool) -> void:
	running = now
	_water.visible = now
	set_process(now)
	_handle.prompt = "Let the chain go" if now else "Pull the chain"
	sound("aquarium_valve", Vector3(0, 1.4, 0.1), -12.0)
	_time = 0.0
	if now:
		_hiss.play()
		Captions.say(self, "The water is warm.")
	else:
		_hiss.stop()


func _process(delta: float) -> void:
	_time += delta
	if _time > 60.0:
		_run(false)
		Captions.say(self, "One minute is up. Turn around for the other side.")
		return
	for i: int in 90:
		var angle := i * 2.399
		var out := 0.09 * sqrt((i % 30) / 30.0)
		var fall := fmod(_time * 2.4 + i * 0.137, 1.0)
		var spread := 1.0 + fall * 0.9
		_water.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sin(angle) * out * spread, 2.05 - fall * 2.0, 0.48 + cos(angle) * out * spread)))
