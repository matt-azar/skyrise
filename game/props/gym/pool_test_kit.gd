extends Prop
## The chlorine test. Fill the tube, add five drops, shake it and match the color.

const COLORS: Array[Color] = [Color("fbf3d8"), Color("f7e39a"), Color("f2cb4e"), Color("e8a12a"), Color("d9781c")]
const AMOUNTS: Array[float] = [0.0, 0.5, 1.0, 2.0, 3.0]

var _station: PropStation
var _tube: Node3D
var _water: MeshInstance3D
var _look := StandardMaterial3D.new()
var _bottle: Node3D
var _step := 0
var _drops := 0
var _busy := false


func _ready() -> void:
	words("CHLORINE", 0.028, Vector3(0.28, 1.085, -0.128), Color("f1ece0"), "round")
	for i: int in 5:
		var swatch := box(Vector3(0.05, 0.08, 0.003), Vector3(0.13 + i * 0.075, 1.02, -0.125), "#" + COLORS[i].to_html(false) + " r0.5")
		swatch.rotation.x = deg_to_rad(-12)
		words(str(AMOUNTS[i]), 0.022, Vector3(0.13 + i * 0.075, 0.96, -0.108), Color("f1ece0"), "bold")
	_tube = pivot(Vector3(0.28, 0.926, 0.03))
	var glass := lathe([Vector2(0.017, 0.0), Vector2(0.018, 0.13)] as Array[Vector2], Vector3.ZERO, "#cfe6ee r0.05 a0.3", _tube)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look.albedo_color = Color(0.75, 0.88, 0.92, 0.75)
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.roughness = 0.1
	_water = lathe([Vector2(0.0, 0.002), Vector2(0.0155, 0.002), Vector2(0.0155, 0.10), Vector2(0.0, 0.10)] as Array[Vector2], Vector3.ZERO, GymClub.WHITE, _tube)
	_water.material_override = _look
	_water.hide()
	_bottle = pivot(Vector3(0.42, 0.926, 0.04))
	lathe([Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.018, 0.05), Vector2(0.008, 0.06), Vector2(0.004, 0.082), Vector2(0.0, 0.083)] as Array[Vector2], Vector3.ZERO, "#7a4a1c r0.25", _bottle)
	box(Vector3(0.001, 0.022, 0.024), Vector3(-0.0175, 0.028, 0), "#f4efe0 r0.8", _bottle)
	# A tap for samples, and the scoop.
	tube([Vector3(-0.3, 1.12, -0.28), Vector3(-0.3, 1.2, -0.22), Vector3(-0.3, 1.2, -0.12), Vector3(-0.3, 1.14, -0.09)] as Array[Vector3], 0.012, "chrome")
	lathe([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.055, 0.075), Vector2(0.051, 0.075), Vector2(0.037, 0.004), Vector2(0.0, 0.004)] as Array[Vector2], Vector3(-0.52, 0.9, 0.05), "#f1ece0 r0.4")
	_station = station("Test the water", "", Vector3(0.75, 0.4, 0.5), Vector3(0.28, 1.05, 0.0), Vector3(0.28, 1.28, 0.52), Vector3(0.28, 1.0, -0.05))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_reset)


func _on_began() -> void:
	_reset()
	_station.say_hint("[Space]  Fill the tube     [Esc]  Leave")


func _reset() -> void:
	_step = 0
	_drops = 0
	_busy = false
	_water.hide()
	_look.albedo_color = Color(0.75, 0.88, 0.92, 0.75)
	_tube.position = Vector3(0.28, 0.926, 0.03)
	_tube.rotation = Vector3.ZERO


func _on_pressed(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if _step == 3:
		_choose(Captions.picked(event))
		return
	if not event.is_action_pressed(&"fire"):
		return
	match _step:
		0:
			_fill()
		1:
			_drop()
		2:
			_shake()


func _fill() -> void:
	_busy = true
	sound("gym_pool_wade", Vector3(-0.3, 1.1, -0.1), -14.0, 1.6)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tube, ^"position", Vector3(-0.3, 1.0, -0.09), 0.5)
	tween.tween_callback(_water.show)
	tween.tween_interval(0.5)
	tween.tween_property(_tube, ^"position", Vector3(0.28, 0.98, 0.09), 0.5)
	tween.tween_callback(func() -> void:
		_step = 1
		_busy = false
		_station.say_hint("[Space]  Add a drop.  Five in all"))


func _drop() -> void:
	_busy = true
	_drops += 1
	var home := Vector3(0.42, 0.926, 0.04)
	var over := Vector3(0.28, 1.2, 0.09)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if _drops == 1:
		tween.tween_property(_bottle, ^"position", over, 0.4)
		tween.parallel().tween_property(_bottle, ^"rotation:z", PI, 0.4)
	tween.tween_property(_bottle, ^"position:y", over.y - 0.012, 0.08)
	tween.tween_callback(sound.bind("gym_pool_drop", Vector3(0.28, 1.0, 0.09), -10.0, 1.0 + _drops * 0.04))
	tween.tween_property(_bottle, ^"position:y", over.y, 0.08)
	if _drops == 5:
		tween.tween_property(_bottle, ^"position", home, 0.4)
		tween.parallel().tween_property(_bottle, ^"rotation:z", 0.0, 0.4)
	tween.tween_callback(func() -> void:
		_busy = false
		if _drops == 5:
			_step = 2
			_station.say_hint("[Space]  Shake it"))


func _shake() -> void:
	_busy = true
	var amount := float(GymPool.of(self).settings.chlorine)
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_tube, ^"rotation:z", 0.5 if i % 2 == 0 else -0.5, 0.11)
		tween.tween_callback(sound.bind("gym_pool_splash_plop", Vector3(0.28, 1, 0.1), -24.0, 1.6))
	tween.tween_property(_tube, ^"rotation:z", 0.0, 0.1)
	tween.tween_property(_look, ^"albedo_color", _color_of(amount), 1.0)
	tween.parallel().tween_property(_tube, ^"position", Vector3(0.28, 0.93, -0.06), 0.6)
	tween.tween_callback(func() -> void:
		_step = 3
		_busy = false
		_station.say_hint("[1]  Add a scoop to the pool     [2]  Leave it     [Esc]  Leave")
		Captions.say(self, _verdict(amount), 5.0))


func _choose(which: int) -> void:
	var pool := GymPool.of(self)
	if which == 0:
		pool.put(&"chlorine", minf(float(pool.settings.chlorine) + 0.5, 3.0))
		sound("gym_pool_towel", Vector3(-0.5, 1, 0), -10.0, 1.4)
		Captions.say(self, "One scoop. Test it again to see.")
		_on_began()
	elif which == 1:
		Captions.say(self, "You write it on the card. Under yours, in the same column: 0064, every night.")
		_on_began()


func _verdict(amount: float) -> String:
	if amount < 1.0:
		return "%.1f. A little low." % amount
	return "%.1f. Just right." % amount if amount <= 2.0 else "%.1f. Too much. Everybody will have pink eyes." % amount


func _color_of(amount: float) -> Color:
	for i: int in 4:
		if amount <= AMOUNTS[i + 1]:
			var color := COLORS[i].lerp(COLORS[i + 1], inverse_lerp(AMOUNTS[i], AMOUNTS[i + 1], amount))
			color.a = 0.9
			return color
	return COLORS[4]
