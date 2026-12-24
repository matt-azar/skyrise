extends LabFilesInside
## The three official explanations: a balloon, some swamp gas and the planet Venus.

var is_full := false
var is_lit := false
var _balloon: MeshInstance3D
var _string: MeshInstance3D
var _puff: MeshInstance3D
var _puff_paint: StandardMaterial3D
var _venus: MeshInstance3D
var _venus_paint: StandardMaterial3D
var _valve: Interactable
var _switch: Interactable
var _gas := 0.0


func fill() -> void:
	straw(40, 0.03)
	var art := LabFilesArt.new()
	# A gas bottle, for the balloon
	art.lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.01), Vector2(0.075, 0.36), Vector2(0.05, 0.42), Vector2(0.02, 0.44), Vector2(0.018, 0.47), Vector2(0.0, 0.47)], Vector3(-0.46, 0.02, 0.02), "#8d8b80 r0.45 m0.3", Vector3.ZERO, 24)
	art.lathe([Vector2(0.03, 0.0), Vector2(0.034, 0.004), Vector2(0.03, 0.012), Vector2(0.0, 0.012)], Vector3(-0.46, 0.49, 0.02), "#a02c22 r0.4", Vector3.ZERO, 16)
	art.text("BALLOON", 0.03, Vector3(-0.46, 0.25, 0.0965), "#26282a r0.6", "sign")
	art.text("USE FIRST", 0.018, Vector3(-0.46, 0.21, 0.0965), "#26282a r0.6", "sign")
	# A jar of gas from a swamp
	art.lathe([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.09, 0.01), Vector2(0.09, 0.17), Vector2(0.06, 0.2), Vector2(0.06, 0.215)], Vector3(0.0, 0.02, 0.04), "#b9c6a8 r0.08 a0.4", Vector3.ZERO, 24)
	art.lathe([Vector2(0.066, 0.0), Vector2(0.066, 0.025), Vector2(0.0, 0.028)], Vector3(0.0, 0.225, 0.04), "#a9adae r0.35 m0.8", Vector3.ZERO, 24)
	art.box(Vector3(0.1, 0.06, 0.002), Vector3(0, 0.1, 0.1305), "#ece6d4 r0.8")
	art.text("SWAMP GAS", 0.018, Vector3(0, 0.112, 0.132), "#26241f r0.8", "sign")
	art.text("USE SECOND", 0.012, Vector3(0, 0.088, 0.132), "#26241f r0.8", "typed")
	# Venus, on a stand
	art.lathe([Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.02), Vector2(0.02, 0.04), Vector2(0.0, 0.04)], Vector3(0.44, 0.02, 0.02), "#17130f r0.35", Vector3.ZERO, 24)
	art.cylinder(0.007, 0.28, Vector3(0.44, 0.18, 0.02), "#b08d4a r0.35 m0.85")
	art.box(Vector3(0.12, 0.04, 0.002), Vector3(0.44, 0.09, 0.09), "#ece6d4 r0.8", Vector3(-12, 0, 0))
	art.text("PLANET VENUS", 0.015, Vector3(0.44, 0.092, 0.0925), "#26241f r0.8", "sign", Vector3(-12, 0, 0))
	crate.part(art.build(), Vector3.ZERO, self)
	_balloon = crate.part(Shapes.lathe(PackedVector2Array([Vector2(0.01, -0.03), Vector2(0.03, 0.0), Vector2(0.15, 0.15), Vector2(0.2, 0.3), Vector2(0.17, 0.43), Vector2(0.09, 0.51), Vector2(0.0, 0.53)]), Blocks.material("#d8d6cc r0.35"), 24), Vector3(-0.46, 0.5, 0.02), self)
	_balloon.visibility_range_end = 0
	_string = crate.cylinder(0.002, 1.0, Vector3.ZERO, "#e4dfcd r0.9", self)
	_string.visibility_range_end = 0
	_string.hide()
	_puff = crate.ball(0.12, Vector3(0, 0.36, 0.06), "#c9d6a0 r1", self)
	_puff_paint = LabFilesKit.own_paint(_puff, Color("c9d69a"), 0.4)
	_puff_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff.hide()
	_venus = crate.ball(0.052, Vector3(0.44, 0.36, 0.02), "#fff2d0 r0.6", self)
	_venus_paint = LabFilesKit.own_paint(_venus, Color("efe4c8"), 0.0)
	_valve = use("", Vector3(0.18, 0.52, 0.18), Vector3(-0.46, 0.28, 0.02), func(_player: Player) -> void:
		is_full = not is_full
		hear("lab_files_balloon" if is_full else "lab_files_hush", -8.0)
		_show(false)
		tell("\"It was a weather balloon.\"" if is_full else "It was not a weather balloon."))
	_valve.name = "Balloon"
	use("Let out some gas", Vector3(0.2, 0.28, 0.2), Vector3(0, 0.15, 0.04), func(_player: Player) -> void:
		if _gas <= 0.0:
			_gas = 1.0
			hear("lab_files_gas", -7.0)
			_puff.show()
			tell("\"It was swamp gas.\" It smells of eggs, and of being told not to worry.")).name = "Gas"
	_switch = use("", Vector3(0.2, 0.42, 0.2), Vector3(0.44, 0.22, 0.02), func(_player: Player) -> void:
		is_lit = not is_lit
		hear("lab_files_lamp", -8.0)
		_show(false)
		if is_lit:
			tell("\"It was the planet Venus.\" The telephones will start any minute."))
	_switch.name = "Venus"
	_show()


func _show(instant := true) -> void:
	_valve.prompt = "Let it down" if is_full else "Fill the balloon"
	_switch.prompt = "Put out Venus" if is_lit else "Light Venus"
	_venus_paint.emission_energy_multiplier = 5.0 if is_lit else 0.0
	var size := 1.0 if is_full else 0.12
	var at := Vector3(-0.46, 1.05, 0.62) if is_full else Vector3(-0.46, 0.52, 0.02)
	if instant:
		_balloon.scale = Vector3.ONE * size
		_balloon.position = at
	else:
		var tween := create_tween().set_parallel()
		tween.tween_property(_balloon, "scale", Vector3.ONE * size, 2.6 if is_full else 1.2)
		tween.tween_property(_balloon, "position", at, 2.8 if is_full else 1.2).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if not is_seen(9.0):
		return
	if _gas > 0.0:
		_gas -= delta / 3.5
		_puff.position = Vector3(0.05 * sin(_gas * 9.0), 0.3 + (1.0 - _gas) * 0.5, 0.06 + (1.0 - _gas) * 0.4)
		_puff.scale = Vector3.ONE * (0.3 + (1.0 - _gas) * 1.6)
		_puff_paint.albedo_color.a = 0.4 * _gas
		if _gas <= 0.0:
			_puff.hide()
	if is_full:
		_balloon.rotation.z = 0.05 * sin(Time.get_ticks_msec() * 0.0009)
	var from := Vector3(-0.46, 0.5, 0.02)
	var to := _balloon.position + Vector3(0, -0.03, 0) * _balloon.scale.x
	_string.visible = from.distance_to(to) > 0.06
	if _string.visible:
		_string.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())).scaled_local(Vector3(1, from.distance_to(to), 1)), (from + to) / 2)


func capture() -> Variant:
	return {"full": is_full, "lit": is_lit}


func restore(state: Variant) -> void:
	is_full = bool(state.full)
	is_lit = bool(state.lit)
	_show()
