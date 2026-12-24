class_name HospitalSurgerySterilizer
extends Prop
## The steam sterilizer: a drum with a wheel on its door, a gauge and a valve. It
## simmers. Let the steam out first, and the door opens on a rack of warm instruments.

const DRUM := Vector3(0, 1.08, 0)
const FRONT := 0.4

var pressure := 1.0
var is_open := false
var valve_open := false

var _door: Node3D
var _wheel: Node3D
var _needle: Node3D
var _valve: Node3D
var _steam: Array[MeshInstance3D] = []
var _simmer: AudioStreamPlayer3D
var _handle: Interactable
var _knob: Interactable
var _inside: Interactable
var _time := 0.0


func _ready() -> void:
	_door = pivot(DRUM + Vector3(-0.3, 0, FRONT))
	var still := pivot(Vector3(0.3, 0, 0), _door)
	HospitalSurgery.add(still, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.305, 0.0), Vector2(0.312, 0.008), Vector2(0.312, 0.034), Vector2(0.29, 0.046), Vector2(0.2, 0.07), Vector2(0.0, 0.082)]), Blocks.material(HospitalSurgery.STEEL), 40), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	for i: int in 8:
		var way := Vector2.from_angle(TAU * i / 8.0 + 0.2) * 0.288
		HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.026, 0.03, 0.026), HospitalSurgery.BRASS), Vector3(way.x, way.y, 0.05), Vector3(PI / 2, 0, 0))
	HospitalSurgery.add(still, Blocks.rounded_mesh(Vector3(0.05, 0.12, 0.05), 0.01, HospitalSurgery.STEEL_DARK), Vector3(-0.3, 0, 0.01))
	HospitalSurgery.weld(still)
	_wheel = pivot(Vector3(0.3, 0, 0.13), _door)
	HospitalSurgery.bar(_wheel, HospitalSurgery.hoop(0.135, 32), 0.012, HospitalSurgery.ENAMEL)
	for i: int in 4:
		HospitalSurgery.bar(_wheel, [Vector3(0, 0, -0.02), Vector3(cos(TAU * i / 4.0), sin(TAU * i / 4.0), 0) * 0.13], 0.009, HospitalSurgery.STEEL)
	HospitalSurgery.add(_wheel, Blocks.cylinder_mesh(Vector3(0.05, 0.08, 0.05), HospitalSurgery.STEEL), Vector3(0, 0, -0.02), Vector3(PI / 2, 0, 0))
	HospitalSurgery.weld(_wheel)
	_needle = pivot(Vector3(0.16, 1.62, 0.212))
	HospitalSurgery.cut(_needle, [Vector2(-0.003, -0.012), Vector2(0.003, -0.012), Vector2(0.0006, 0.05), Vector2(-0.0006, 0.05)], 0.0015, "#a02818 r0.4")
	_valve = pivot(Vector3(-0.16, 1.62, 0.1))
	HospitalSurgery.bar(_valve, [Vector3(-0.045, 0, 0), Vector3(0.045, 0, 0)], 0.008, HospitalSurgery.COBALT)
	HospitalSurgery.bar(_valve, [Vector3(0, 0, 0), Vector3(0, -0.06, 0)], 0.007, HospitalSurgery.BRASS)
	var rack := pivot(DRUM + Vector3(0, -0.12, 0.05))
	for i: int in 4:
		var id: String = ["clamp", "scissors", "forceps", "needle_holder"][i]
		var tool := HospitalSurgeryTools.make(id)
		tool.position = Vector3(-0.13 + i * 0.087, 0.01, 0.04)
		tool.rotation.y = PI / 2
		rack.add_child(tool)
	for i: int in 9:
		HospitalSurgery.bar(rack, [Vector3(-0.2 + i * 0.05, 0, -0.2), Vector3(-0.2 + i * 0.05, 0, 0.2)], 0.0025, HospitalSurgery.STEEL, 5)
	HospitalSurgery.weld(rack)
	for i: int in 9:
		_steam.append(ball(0.05, Vector3.ZERO, "#f0f4f6 r1 a0.13"))
	_simmer = loop("loop_hospital_surgery_simmer", DRUM, -20.0, 9.0)
	_handle = handle("Open the sterilizer", Vector3(0.6, 0.6, 0.2), Vector3(0.3, 0, 0.08), func(_player: Player) -> void: swing(), _door)
	_knob = handle("Let the steam out", Vector3(0.16, 0.18, 0.16), _valve.position, func(_player: Player) -> void: let_off())
	_inside = handle("Look at the rack", Vector3(0.42, 0.2, 0.3), DRUM + Vector3(0, -0.04, 0.2), func(_player: Player) -> void:
		Captions.say(self, "Warm, dry and perfectly clean. One of them is a bottle opener."))
	remember()
	_show()


func capture() -> Variant:
	return {"open": is_open, "pressure": pressure}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	is_open = bool(saved.get("open", false))
	pressure = float(saved.get("pressure", 1.0))
	_door.rotation.y = -1.95 if is_open else 0.0
	_show()


func let_off() -> void:
	valve_open = not valve_open
	if valve_open and pressure > 0.05:
		sound("hospital_surgery_hiss", _valve.position, -4.0)
	else:
		sound("hospital_surgery_lever", _valve.position, -12.0)
	create_tween().tween_property(_valve, "rotation:y", 1.4 if valve_open else 0.0, 0.3)
	_show()


func swing() -> void:
	if not is_open and pressure > 0.12:
		sound("hospital_surgery_lever", DRUM, -10.0, 0.8)
		create_tween().tween_property(_wheel, "rotation:z", 0.12, 0.1)
		create_tween().tween_property(_wheel, "rotation:z", 0.0, 0.2).set_delay(0.12)
		Captions.say(self, "Not under pressure. Let the steam out first.")
		return
	is_open = not is_open
	sound("hospital_surgery_wheel", DRUM + Vector3(0, 0, 0.4), -8.0)
	var tween := create_tween()
	if is_open:
		tween.tween_property(_wheel, "rotation:z", TAU * 0.75, 0.7).from(0.0)
		tween.tween_property(_door, "rotation:y", -1.95, 0.9).set_trans(Tween.TRANS_SINE)
	else:
		valve_open = false
		_valve.rotation.y = 0.0
		tween.tween_property(_door, "rotation:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
		tween.tween_property(_wheel, "rotation:z", 0.0, 0.6)
	_show()


func _show() -> void:
	_handle.prompt = "Close the sterilizer" if is_open else "Open the sterilizer"
	_knob.prompt = "Close the valve" if valve_open else "Let the steam out"
	_inside.collision_layer = Interactable.LAYER if is_open else 0


func _process(delta: float) -> void:
	if HospitalSurgery.distance(self) > 9.0:
		if _simmer.playing:
			_simmer.stop()
		return
	_time += delta
	if valve_open or is_open:
		pressure = move_toward(pressure, 0.0, delta / 2.4)
	else:
		pressure = move_toward(pressure, 1.0, delta / 25.0)
	if pressure > 0.2 and not _simmer.playing:
		_simmer.play()
	elif pressure <= 0.2 and _simmer.playing:
		_simmer.stop()
	_needle.rotation.z = lerpf(2.2, -1.5, pressure) + sin(_time * 17.0) * 0.012 * pressure
	var much := 1.0 if valve_open and pressure > 0.02 else 0.14 * pressure
	for i: int in _steam.size():
		var up := fmod(_time * (0.9 if much > 0.5 else 0.45) + i / 9.0, 1.0)
		_steam[i].visible = much > 0.02
		_steam[i].position = _valve.position + Vector3(sin(i * 2.1 + _time) * 0.07 * up, 0.03 + up * 0.7 * (0.35 + much), 0.03 * up)
		_steam[i].scale = Vector3.ONE * (0.2 + up * 2.4 * (0.4 + much)) * sin(up * PI) * minf(much * 3.0, 1.0)
