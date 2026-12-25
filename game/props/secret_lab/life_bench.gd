class_name LabLifeBench
extends LabLife
## What works on the laboratory's middle bench: a gas burner under a flask, and a
## small centrifuge. The bench is in the prop's data.

const BURNER := Vector3(0.25, 0.92, 0.16)
const SPINNER := Vector3(1.2, 0.92, 0.1)
const COLORS: Array[Color] = [Color("7fa8a0"), Color("8a9a4c"), Color("b98a3a"), Color("a8553a"), Color("6a4a7a"), Color("4a6a94")]

var is_lit := false
var is_spinning := false
var color := 0

var _flame: MeshInstance3D
var _liquid: MeshInstance3D
var _paint: StandardMaterial3D
var _flame_handle: Interactable
var _hiss: AudioStreamPlayer3D
var _head: Node3D
var _lid: Node3D
var _spin_handle: Interactable
var _speed := 0.0
var _whir: AudioStreamPlayer3D
var _warm := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.046, 0.008), Vector2(0.014, 0.018), Vector2(0.009, 0.022), Vector2(0.009, 0.075), Vector2(0.011, 0.077), Vector2(0.011, 0.095), Vector2(0, 0.095)], BURNER, "#8f9496 r0.35 m0.8")
	tube([BURNER + Vector3(-0.01, 0.014, 0), BURNER + Vector3(-0.08, 0.01, 0.0), BURNER + Vector3(-0.16, 0.008, -0.06), BURNER + Vector3(-0.2, 0.01, -0.2)], 0.006, "#a8553a r0.8")
	for leg: int in 3:
		var way := Vector3(sin(TAU * leg / 3.0), 0, cos(TAU * leg / 3.0))
		tube([BURNER + way * 0.085, BURNER + way * 0.055 + Vector3(0, 0.17, 0)], 0.004, "#26282a r0.5 m0.4")
	cylinder(0.062, 0.004, BURNER + Vector3(0, 0.172, 0), "#5a5c5c r0.6 m0.5")
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.08
	_paint.albedo_color = COLORS[0]
	_liquid = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.012), Vector2(0.05, 0.05), Vector2(0.036, 0.07), Vector2(0, 0.071)]), _paint, 20), BURNER + Vector3(0, 0.175, 0))
	lathe([Vector2(0.037, 0.07), Vector2(0.02, 0.09), Vector2(0.014, 0.1), Vector2(0.014, 0.15), Vector2(0.018, 0.153)], BURNER + Vector3(0, 0.175, 0), "#d5e2e0 r0.05")
	_flame = lathe([Vector2(0, 0), Vector2(0.008, 0.004), Vector2(0.011, 0.02), Vector2(0.007, 0.045), Vector2(0, 0.068)], BURNER + Vector3(0, 0.096, 0), "#6aa8ff g2.5")
	_hiss = loop("loop_lab_life_simmer", BURNER, -14.0, 7.0)
	_flame_handle = handle("", Vector3(0.16, 0.14, 0.16), BURNER + Vector3(0, 0.07, 0.02), func(_player: Player) -> void: _light(not is_lit))
	handle("Swirl the flask", Vector3(0.15, 0.17, 0.15), BURNER + Vector3(0, 0.25, 0), func(_player: Player) -> void: _swirl())
	# The centrifuge, for test tubes
	lathe([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.125, 0.01), Vector2(0.125, 0.11), Vector2(0.118, 0.12), Vector2(0.105, 0.12), Vector2(0.102, 0.05), Vector2(0, 0.05)], SPINNER, "#8d8b80 r0.45")
	_head = pivot(SPINNER + Vector3(0, 0.07, 0))
	cylinder(0.03, 0.03, Vector3.ZERO, "#b9bcbd r0.3 m0.9", _head)
	for i: int in 4:
		var holder := pivot(Vector3.ZERO, _head)
		holder.rotation.y = PI / 2.0 * i
		tube([Vector3(0, 0.01, 0.025), Vector3(0, -0.005, 0.085)], 0.011, "#b9bcbd r0.3 m0.9" if i % 2 else "#a8553a r0.4", holder)
	_lid = pivot(SPINNER + Vector3(0, 0.122, -0.115))
	lathe([Vector2(0.12, 0), Vector2(0.122, 0.006), Vector2(0.11, 0.022), Vector2(0, 0.03)], Vector3(0, 0, 0.115), "#8d8b80 r0.45", _lid)
	ball(0.014, Vector3(0, 0.036, 0.115), "#17130f r0.35", _lid)
	_whir = loop("loop_office80_motor", SPINNER, -16.0, 7.0)
	_spin_handle = handle("", Vector3(0.28, 0.2, 0.28), SPINNER + Vector3(0, 0.09, 0), func(_player: Player) -> void: _spin(not is_spinning))
	_light(false, true)
	_spin(false, true)
	set_process(false)


func capture() -> Variant:
	return color


func restore(state: Variant) -> void:
	color = int(state) % COLORS.size()
	_paint.albedo_color = COLORS[color]


func _light(now: bool, instant := false) -> void:
	is_lit = now
	_flame.visible = now
	_flame_handle.prompt = "Turn off the burner" if now else "Light the burner"
	if instant:
		return
	noise("lab_life_tape" if not now else "lab_life_towel", BURNER, -14.0, 1.6)
	if now:
		_hiss.play()
		_warm = 0.0
		set_process(true)
	else:
		_hiss.stop()


func _swirl() -> void:
	noise("lab_life_pour_wet", BURNER, -12.0, 1.3)
	var tween := create_tween()
	for turn: int in 4:
		tween.tween_property(_liquid, ^"rotation", Vector3(0.12 * cos(turn * PI / 2.0), 0, 0.12 * sin(turn * PI / 2.0)), 0.12)
	tween.tween_property(_liquid, ^"rotation", Vector3.ZERO, 0.12)
	_change()


func _change() -> void:
	color = (color + 1) % COLORS.size()
	create_tween().tween_property(_paint, ^"albedo_color", COLORS[color], 1.2)


func _spin(now: bool, instant := false) -> void:
	is_spinning = now
	_spin_handle.prompt = "Stop the centrifuge" if now else "Start the centrifuge"
	if instant:
		_lid.rotation.x = -1.7
		return
	noise("lab_life_can", SPINNER, -12.0, 0.8)
	create_tween().tween_property(_lid, ^"rotation:x", 0.0 if now else -1.7, 0.4).set_delay(0.0 if now else 1.4)
	if now:
		_whir.play()
		set_process(true)


func _process(delta: float) -> void:
	if away() > 9.0:
		if is_lit:
			_light(false)
		if is_spinning:
			_spin(false)
	if is_lit:
		_flame.scale = Vector3(1.0, 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.031) + 0.06 * sin(Time.get_ticks_msec() * 0.053), 1.0)
		_warm += delta
		if _warm > 5.0:
			_warm = 0.0
			_change()
	_speed = move_toward(_speed, 30.0 if is_spinning else 0.0, delta * 14.0)
	_head.rotate_y(_speed * delta)
	_whir.pitch_scale = 0.4 + _speed / 30.0
	if _speed <= 0.0 and _whir.playing and not is_spinning:
		_whir.stop()
	if not is_lit and not is_spinning and _speed <= 0.0:
		set_process(false)
