extends Prop
## Gaslight: a wall bracket, the gasolier over the table, a hanging globe, or the brass
## wheel that turns them all down. Each bracket has a tap of its own. The light on the
## room comes from the theater's two lamps; these are only the flames.

@export var kind := "bracket" ## bracket, gasolier, globe or wheel
@export var burning := true

var _flames: Array[MeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _tap: Interactable
var _wheel: Node3D
var _house: HospitalTheater


func _ready() -> void:
	remember()
	match kind:
		"bracket":
			_add_flame(Vector3(0, 0.235, 0.3), 0.62)
			_tap = handle("", Vector3(0.24, 0.5, 0.42), Vector3(0, 0.12, 0.2), func(_by: Player) -> void:
				burning = not burning
				sound("hospital_theater_gas_up" if burning else "hospital_theater_gas_down", Vector3(0, 0.2, 0.3), -16.0, 1.25)
				_show())
		"gasolier":
			for i: int in 6:
				_add_flame(Vector3(sin(i * TAU / 6.0) * 0.46, 0.235, cos(i * TAU / 6.0) * 0.46), 0.6)
			_tap = handle("", Vector3(0.34, 0.5, 0.34), Vector3(0, -0.02, 0), _turn)
		"globe":
			_add_flame(Vector3(0, -0.02, 0), 0.5)
		"wheel":
			_wheel = pivot(Vector3(0, 1.0, 0.0))
			_wheel.rotation.x = 0.5
			part(Shapes.lathe(PackedVector2Array([Vector2(0.105, -0.012), Vector2(0.125, -0.012), Vector2(0.133, 0), Vector2(0.125, 0.012), Vector2(0.105, 0.012), Vector2(0.098, 0), Vector2(0.105, -0.012)]), Blocks.material("#b58a3e r0.25 m0.9")), Vector3.ZERO, _wheel)
			for i: int in 4:
				var spoke := rounded(Vector3(0.012, 0.01, 0.1), 0.004, Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0)) * 0.055, "#b58a3e r0.25 m0.9", _wheel)
				spoke.rotation.y = i * PI / 2.0
			ball(0.024, Vector3(0, 0.006, 0), "#b58a3e r0.25 m0.9", _wheel)
			_tap = handle("", Vector3(0.32, 0.34, 0.32), Vector3(0, 1.0, 0), _turn)
	FloorManager.when_complete(func() -> void:
		_house = HospitalTheater.of(self)
		if _house != null:
			_house.gas_changed.connect(_show)
			_show())
	_show()


func _turn(_by: Player) -> void:
	if _house == null:
		return
	var up := _house.gas < 0.5
	sound("hospital_theater_gas_up" if up else "hospital_theater_gas_down", Vector3(0, 0.5, 0), -9.0)
	_house.turn_gas(1.0 if up else HospitalTheater.LOW)
	if _wheel != null:
		create_tween().tween_property(_wheel, ^"rotation:y", _wheel.rotation.y + (TAU if up else -TAU), 1.3).set_trans(Tween.TRANS_SINE)
	_show()


func _add_flame(at: Vector3, size: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/hospital/theater_flame.gdshader") as Shader
	material.set_shader_parameter(&"phase", randf() * 20.0)
	var sheet := QuadMesh.new()
	sheet.material = material
	var made := part(sheet, at)
	made.scale = Vector3.ONE * size
	made.extra_cull_margin = 0.4
	made.visibility_range_end = 0.0
	_flames.append(made)
	_materials.append(material)


func _show() -> void:
	var level := _house.flame if _house != null else 1.0
	for i: int in _flames.size():
		_materials[i].set_shader_parameter(&"level", level if burning else 0.0)
		_flames[i].visible = burning and level > 0.02
	if _tap == null:
		return
	if kind == "bracket":
		_tap.prompt = "Turn off this jet" if burning else "Light this jet"
	else:
		_tap.prompt = "Turn up the gas" if _house != null and _house.gas < 0.5 else "Turn down the gas"


func capture() -> Variant:
	return burning


func restore(state: Variant) -> void:
	burning = bool(state)
	_show()
