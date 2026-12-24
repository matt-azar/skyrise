class_name DinerShowSound
extends Prop
## The sound rack in the booth: an amplifier with tubes for the whole lot, and a monitor
## speaker, so that the projectionist hears the film too.

const LOT_STEPS: Array[float] = [0.0, 0.5, 1.0]

var _show: DinerShow
var _monitor: DinerShowSpeaker
var _monitor_knob: Interactable
var _lot_knob: Interactable
var _dials: Array[Node3D] = []
var _needle: Node3D
var _tubes: StandardMaterial3D


func _ready() -> void:
	remember()
	_monitor = DinerShowSpeaker.new()
	_monitor.name = "Monitor"
	_monitor.on_lot = false
	_monitor.knob = 1
	_monitor.position = Vector3(0, 1.62, 0.2)
	add_child(_monitor)
	for i: int in 2:
		var dial := pivot(Vector3(-0.11 + i * 0.22, 1.17, 0.215))
		cylinder(0.032, 0.026, Vector3.ZERO, "#17191d r0.35", dial).rotation.x = PI / 2.0
		box(Vector3(0.005, 0.026, 0.004), Vector3(0, 0.016, 0.014), "#f1e7d0 r0.5", dial)
		_dials.append(dial)
		words(["MONITOR", "THE LOT"][i], 0.018, Vector3(-0.11 + i * 0.22, 1.108, 0.206), Color("e8dcb8"), "sign").visibility_range_end = 4.0
	_monitor_knob = handle("", Vector3(0.13, 0.13, 0.08), Vector3(-0.11, 1.17, 0.23), func(_player: Player) -> void:
		_monitor.turn()
		sound("click", Vector3(0, 1.17, 0.2), -12.0)
		_update())
	_monitor_knob.name = "MonitorKnob"
	_lot_knob = handle("", Vector3(0.13, 0.13, 0.08), Vector3(0.11, 1.17, 0.23), _turn_lot)
	_lot_knob.name = "LotKnob"
	_needle = pivot(Vector3(0, 1.31, 0.212))
	box(Vector3(0.003, 0.06, 0.002), Vector3(0, 0.03, 0), "#c4202b r0.4", _needle)
	_tubes = Blocks.paint("#ff9a4a r0.2").duplicate() as StandardMaterial3D
	_tubes.emission_enabled = true
	_tubes.emission = Color("ff7a2a")
	for i: int in 5:
		var glass := lathe([Vector2(0.012, 0), Vector2(0.02, 0.012), Vector2(0.022, 0.05), Vector2(0.012, 0.078), Vector2(0, 0.082)], Vector3(-0.17 + i * 0.085, 0.78, 0.12), "#ffb27a r0.15 a0.35")
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wire := cylinder(0.006, 0.045, Vector3(-0.17 + i * 0.085, 0.812, 0.12), "metal")
		(wire.mesh as CylinderMesh).material = _tubes
	Blocks.light_from_probes(self)
	_update()
	FloorManager.when_complete(func() -> void:
		_show = DinerShow.of(self)
		_update())


func _turn_lot(_player: Player) -> void:
	if _show == null:
		return
	sound("click", Vector3(0, 1.17, 0.2), -12.0)
	_show.lot_gain = LOT_STEPS[(_nearest() + 1) % LOT_STEPS.size()]
	_update()


func _nearest() -> int:
	for i: int in LOT_STEPS.size():
		if _show != null and _show.lot_gain <= LOT_STEPS[i] + 0.01:
			return i
	return LOT_STEPS.size() - 1


func _update() -> void:
	_monitor_knob.prompt = _monitor.words_for_knob()
	var lot := _nearest()
	_lot_knob.prompt = ["Turn the lot's speakers on", "Turn the lot's speakers up", "Turn the lot's speakers off"][lot]
	_dials[0].rotation.z = lerpf(2.2, -2.2, _monitor.knob / 3.0)
	_dials[1].rotation.z = lerpf(2.2, -2.2, lot / 2.0)


func _process(delta: float) -> void:
	var on := _show != null and _show.is_playing()
	_tubes.emission_energy_multiplier = 3.0 if on else 0.8
	var swing := (0.35 + 0.5 * absf(sin(Time.get_ticks_msec() * 0.0071) * sin(Time.get_ticks_msec() * 0.0163))) * _show.lot_gain if on else 0.0
	_needle.rotation.z = lerpf(_needle.rotation.z, lerpf(0.9, -0.9, swing), 1.0 - exp(-8.0 * delta))


func capture() -> Variant:
	return {"monitor": _monitor.knob}


func restore(state: Variant) -> void:
	_monitor.knob = int((state as Dictionary).get("monitor", 1)) % DinerShowSpeaker.STEPS.size()
	_update()
