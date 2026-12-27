extends Prop
## A tall glass bell with a pump, a hammer and a feather. With air inside, the hammer wins.
## Without it, nobody does.

const FLOOR_AT := 0.775
const HANG := 1.02 # How far they fall.
const HAMMER_X := -0.09
const FEATHER_X := 0.1
const FLUTTER := 0.22 # Meters a second: as fast as a feather falls here in air.

var air := 1.0
var is_up := true

var _wants := 1.0
var _hammer: Node3D
var _feather: Node3D
var _high := Vector2(HANG, HANG)
var _speed := Vector2.ZERO
var _landed_at := Vector2.ZERO
var _time := 0.0
var _needle: Node3D
var _lever: Node3D
var _valve: Interactable
var _release: Interactable
var _pump: AudioStreamPlayer3D
var _is_moving := false


func _ready() -> void:
	var glass: Array[Vector2] = [Vector2(0.235, 0.0), Vector2(0.24, 0.02), Vector2(0.24, 1.2), Vector2(0.225, 1.29), Vector2(0.17, 1.36), Vector2(0.06, 1.395), Vector2(0.0, 1.4)]
	lathe(glass, Vector3(0, 0.765, 0), "#d8e8e4 r0.04 a0.2").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part(MoonLabParts.of("bell", "Rig"), Vector3.ZERO)
	_hammer = pivot(Vector3(HAMMER_X, 0, 0))
	part(MoonLabParts.of("bell", "Hammer"), Vector3(0, 0.0, 0), _hammer)
	_feather = pivot(Vector3(FEATHER_X, 0, 0))
	_make_feather()
	_needle = pivot(Vector3(-0.08, 0.41, 0.323))
	box(Vector3(0.004, 0.05, 0.002), Vector3(0, 0.018, 0), "#c22a1a r0.5", _needle)
	_lever = pivot(Vector3(0.09, 0.4, 0.318))
	lathe([Vector2(0.018, 0), Vector2(0.018, 0.012), Vector2(0.012, 0.016), Vector2(0, 0.016)], Vector3.ZERO, "#8b9194 r0.4 m0.7", _lever).rotation.x = PI / 2.0
	rounded(Vector3(0.016, 0.075, 0.012), 0.005, Vector3(0, -0.03, 0.016), "#d2571e r0.5", _lever)
	words("PUMP", 0.014, Vector3(-0.08, 0.235, 0.3155), Color("222222"), "sign")
	words("DROP", 0.014, Vector3(0.09, 0.325, 0.3155), Color("e8e2d0"), "sign")
	_valve = handle("Pump out the air", Vector3(0.17, 0.3, 0.1), Vector3(-0.09, 0.36, 0.34), func(_player: Player) -> void: _turn())
	_release = handle("Drop the hammer and feather", Vector3(0.15, 0.3, 0.1), Vector3(0.09, 0.36, 0.34), func(_player: Player) -> void: _go())
	_pump = loop("loop_moon_lab_pump", Vector3(0, 0.3, 0), -14.0, 12.0)
	remember()
	_place()
	_describe()
	set_physics_process(false)
	MoonLabParts.print_nearby(self)


func _make_feather() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 26
	for i: int in STEPS:
		var t := float(i) / STEPS
		var next := float(i + 1) / STEPS
		for side: float in [-1.0, 1.0]:
			var out := side * 0.026 * sin(PI * pow(t, 0.55)) * (0.9 + 0.1 * sin(i * 2.7))
			var root := Vector3(0, 0.014 * sin(PI * t), 0.1 - 0.19 * t)
			var root_next := Vector3(0, 0.014 * sin(PI * next), 0.1 - 0.19 * next)
			var tip := root + Vector3(out, 0.004, -0.024)
			for corner: Vector3 in [root, tip, root_next]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corner)
	var made := part(tool.commit(), Vector3(0, 0.012, 0), _feather)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("f0ece2")
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.roughness = 0.9
	made.material_override = white
	tube([Vector3(0, 0.012, 0.13), Vector3(0, 0.02, 0.05), Vector3(0, 0.026, -0.02), Vector3(0, 0.012, -0.09)], 0.0014, "#d9ceb0 r0.8", _feather)


func _describe() -> void:
	_valve.prompt = "Pump out the air" if _wants > 0.5 else "Let the air back in"
	_release.prompt = "Drop the hammer and feather" if is_up else "Raise the hammer and feather"


func _turn() -> void:
	_wants = 1.0 - _wants
	_describe()
	if _wants < 0.5:
		sound("switch", Vector3(0, 0.3, 0.3), -8.0)
		_pump.play()
	else:
		sound("moon_lab_air", Vector3(0, 0.6, 0.2), -6.0)
	set_physics_process(true)


func _go() -> void:
	if _is_moving:
		return
	_is_moving = true
	sound("click", Vector3(0, 0.4, 0.3), -8.0, 0.8)
	var pull := create_tween()
	pull.tween_property(_lever, ^"rotation:x", 0.7, 0.1)
	pull.tween_property(_lever, ^"rotation:x", 0.0, 0.3)
	if is_up:
		_speed = Vector2.ZERO
		_landed_at = Vector2.ZERO
		_time = 0.0
		is_up = false
		set_physics_process(true)
	else: # The magnets come down for them.
		var tween := create_tween()
		tween.tween_method(func(high: float) -> void:
			_high = Vector2(high, high)
			_place(), 0.0, HANG, 1.6).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			is_up = true
			_is_moving = false
			_describe())
	_describe()


func _physics_process(delta: float) -> void:
	air = move_toward(air, _wants, delta / (5.0 if _wants < 0.5 else 1.6))
	_needle.rotation.z = lerpf(2.356, -2.356, air)
	if air == _wants and _pump.playing:
		_pump.stop()
	if not is_up and _is_moving:
		_fall(delta)
	if air == _wants and not (_is_moving and not is_up):
		set_physics_process(false)


func _fall(delta: float) -> void:
	_time += delta
	var had := _high
	_speed.x += MoonBase.GRAVITY * delta
	_speed.y += (MoonBase.GRAVITY - air * air * MoonBase.GRAVITY * _speed.y / FLUTTER) * delta
	_high = (_high - _speed * delta).max(Vector2.ZERO)
	_place()
	if _high.x == 0.0 and had.x > 0.0:
		_landed_at.x = _time
		sound("moon_lab_hammer", Vector3(0, 0.8, 0), lerpf(-30.0, -4.0, air))
		var base := MoonBase.of(self)
		if base != null:
			base.tell(&"thump", {"at": global_position, "size": 0.05})
	if _high.y == 0.0 and had.y > 0.0:
		_landed_at.y = _time
	if _high == Vector2.ZERO:
		_is_moving = false
		var apart := _landed_at.y - _landed_at.x
		if apart < 0.05:
			MoonBase.enter(self, "feather_drop")
			Captions.say(self, "The hammer and the feather each took %.2f seconds." % _landed_at.x)
		else:
			Captions.say(self, "The hammer took %.1f seconds. The feather took %.1f seconds." % [_landed_at.x, _landed_at.y])


func _place() -> void:
	_hammer.position.y = FLOOR_AT + _high.x * 1.0
	_feather.position.y = FLOOR_AT + _high.y * 1.0
	var sway := air * (1.0 if not is_up and _high.y > 0.0 else 0.0)
	_feather.position.x = FEATHER_X + sin(_time * 4.2) * 0.045 * sway
	_feather.rotation = Vector3(cos(_time * 4.2) * 0.2, _time * 0.8 * air if sway > 0.0 else _feather.rotation.y, cos(_time * 4.2) * -0.5) * Vector3(sway, 1.0, sway)


func capture() -> Variant:
	return {"air": _wants, "up": is_up or _is_moving}


func restore(state: Variant) -> void:
	_wants = float(state.get("air", 1.0))
	air = _wants
	is_up = bool(state.get("up", true))
	_high = Vector2.ONE * (HANG if is_up else 0.0)
	_needle.rotation.z = lerpf(2.356, -2.356, air)
	_place()
	_describe()
