extends Prop
## The decontamination arch: a shower of air and light. A voice asks whoever is in
## it to turn around, and notices whether they do.

const BUTTON := Vector3(0.78, 1.2, 0.36)
const INSIDE := 0.75
const TURNED := 2.0 # Radians.

var is_running := false

var _bars: Array[MeshInstance3D] = []
var _sweep: Node3D
var _air: CPUParticles3D
var _hiss: AudioStreamPlayer3D
var _light: OmniLight3D
var _voice: Voice
var _button: MeshInstance3D
var _round := 0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		_bars.append(box(Vector3(0.012, 1.5, 0.05), Vector3(side * 0.612, 1.15, 0.0), "#d6d8cc r0.4"))
	_sweep = pivot(Vector3(0, 2.0, 0))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.03, 0.5), Vector3(side * 0.606, 0, 0), "#fffdf0 r0.4 g3", _sweep)
	_sweep.hide()
	_air = CPUParticles3D.new()
	_air.emitting = false
	_air.amount = 70
	_air.lifetime = 0.42
	_air.position = Vector3(0, 2.02, 0)
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(0.5, 0.03, 0.26)
	_air.direction = Vector3.DOWN
	_air.spread = 5.0
	_air.initial_velocity_min = 4.0
	_air.initial_velocity_max = 5.0
	_air.gravity = Vector3.ZERO
	var streak := BoxMesh.new()
	streak.size = Vector3(0.003, 0.13, 0.003)
	streak.material = Blocks.material("#f4f6ee r1 a0.28")
	_air.mesh = streak
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_air)
	_hiss = loop("loop_lab_front_shower", Vector3(0, 2.0, 0), -8.0, 16.0)
	_light = lamp(Vector3(0, 1.9, 0), Color("f2f4e4"), 0.0, 3.6)
	_light.hide()
	_voice = Voice.add_to(self, Vector3(0, 2.15, 0), -4.0)
	_voice.earshot = 6.0
	_button = cylinder(0.034, 0.02, BUTTON + Vector3(0, 0, 0.022), "#a81f6b r0.4")
	_button.rotation.x = PI / 2.0
	handle("Press for air and light", Vector3(0.16, 0.18, 0.12), BUTTON, func(_player: Player) -> void: run())


func holds_player() -> bool:
	var player := LabFrontKit.player(self)
	if player == null:
		return false
	var at := to_local(player.global_position)
	return absf(at.x) < INSIDE and absf(at.z) < INSIDE and absf(at.y) < 1.0


func run() -> void:
	_round += 1
	var mine := _round
	var push := create_tween()
	push.tween_property(_button, "position:z", BUTTON.z + 0.014, 0.05)
	push.tween_property(_button, "position:z", BUTTON.z + 0.022, 0.15)
	sound("lab_front_button", BUTTON, -6.0)
	if is_running: # A second press shuts it off.
		_stop()
		return
	is_running = true
	sound("lab_front_blast", Vector3(0, 2.0, 0), -8.0)
	_hiss.play()
	_air.emitting = true
	_sweep.show()
	_light.show()
	set_process(true)
	for bar: MeshInstance3D in _bars:
		bar.set_surface_override_material(0, Blocks.material("#fbfbee r0.4 g1.8"))
	_voice.speak("lab_front/decon_begin")
	if not await _pause(3.6, mine):
		return
	if holds_player():
		_voice.speak("lab_front/decon_turn")
		var player := LabFrontKit.player(self)
		var before := player.yaw
		var turned := false
		for i: int in 25:
			if not await _pause(0.2, mine):
				return
			turned = turned or absf(wrapf(player.yaw - before, -PI, PI)) > TURNED
			if turned and i > 6:
				break
		if holds_player():
			_voice.speak("lab_front/decon_turned" if turned else "lab_front/decon_stood")
			if not await _pause(3.2, mine):
				return
	_stop()
	if holds_player():
		_voice.speak("lab_front/decon_end")


## False if it was stopped or started again meanwhile.
func _pause(seconds: float, mine: int) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return is_inside_tree() and is_running and mine == _round


func _stop() -> void:
	is_running = false
	_hiss.stop()
	_air.emitting = false
	_sweep.hide()
	_light.hide()
	set_process(false)
	sound("lab_front_lever", Vector3(0, 2.0, 0), -10.0, 0.8)
	for bar: MeshInstance3D in _bars:
		bar.set_surface_override_material(0, null)


func _process(_delta: float) -> void:
	if not is_running:
		set_process(false)
		return
	var time := Time.get_ticks_msec() / 1000.0
	_sweep.position.y = 1.15 + 0.7 * sin(time * 1.7)
	_light.position.y = _sweep.position.y
	_light.light_energy = 0.9 + 0.25 * sin(time * 9.0)
