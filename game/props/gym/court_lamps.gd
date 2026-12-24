class_name GymCourtLamps
extends Prop
## The hall's big lamps, eight in two banks. They strike slowly: a clunk, a
## flicker, a cold glow, and half a minute until they are really bright. The
## origin is on the floor in the middle of the court.

const HIGH := 7.12
const PLACES: Array[Vector2] = [Vector2(-2.45, -9.9), Vector2(2.45, -9.9), Vector2(-2.45, -3.3), Vector2(2.45, -3.3),
	Vector2(-2.45, 3.3), Vector2(2.45, 3.3), Vector2(-2.45, 9.9), Vector2(2.45, 9.9)]
const COLD := Color(0.62, 0.86, 1.0)
const WARM := Color(1.0, 0.94, 0.84)
const ENERGY := 5.2
const WARM_UP := 14.0

var lit: Array[bool] = [true, true] ## North, then south.

var _lamps: Array[Light3D] = []
var _glows: Array[StandardMaterial3D] = []
var _level: Array[float] = []
var _wait: Array[float] = []


func _ready() -> void:
	remember()
	add_to_group(&"gym_court_lamps")
	for i: int in PLACES.size():
		var at := Vector3(PLACES[i].x, HIGH, PLACES[i].y)
		var light := SpotLight3D.new()
		light.position = at
		light.rotation.x = -PI / 2.0
		light.spot_range = 11.0
		light.spot_angle = 68.0
		light.spot_angle_attenuation = 0.7
		light.spot_attenuation = 0.7
		light.light_specular = 0.6
		light.light_size = 0.2
		light.light_bake_mode = Light3D.BAKE_DISABLED
		add_child(light)
		_lamps.append(light)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.85, 0.85, 0.82)
		glow.emission_enabled = true
		_glows.append(glow)
		var bulb := part(Shapes.sphere(Vector3(0.34, 0.16, 0.34), glow, 16), at + Vector3.UP * 0.03)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_level.append(1.0)
		_wait.append(0.0)
	_show_all()
	set_process(false)


func switch(bank: int) -> void:
	lit[bank] = not lit[bank]
	for i: int in PLACES.size():
		if _bank(i) != bank:
			continue
		_wait[i] = randf_range(0.0, 1.6) if lit[bank] else 0.0
		if lit[bank]:
			_level[i] = 0.0
	sound("gym_court_lamp_on" if lit[bank] else "gym_court_lamp_off", Vector3(0, HIGH, -6.6 if bank == 0 else 6.6), 2.0)
	set_process(true)


static func _bank(i: int) -> int:
	return 0 if PLACES[i].y < 0.0 else 1


func _process(delta: float) -> void:
	var busy := false
	for i: int in PLACES.size():
		var goal := 1.0 if lit[_bank(i)] else 0.0
		if _level[i] == goal:
			continue
		busy = true
		if goal > 0.0:
			_wait[i] -= delta
			if _wait[i] <= 0.0:
				_level[i] = minf(_level[i] + delta / WARM_UP, 1.0)
		else:
			_level[i] = maxf(_level[i] - delta * 5.0, 0.0)
		_show(i)
	if not busy:
		set_process(false)


func _show_all() -> void:
	for i: int in PLACES.size():
		_show(i)


func _show(i: int) -> void:
	var level := _level[i]
	var bright := level * level * 0.85 + minf(level * 8.0, 0.15)
	if level > 0.0 and level < 0.07: # Striking.
		bright = 0.18 if sin(level * 1900.0 + i) + sin(level * 3100.0) > 0.4 else 0.02
	var color := COLD.lerp(WARM, smoothstep(0.1, 0.9, level))
	_lamps[i].light_color = color
	_lamps[i].light_energy = ENERGY * bright
	_lamps[i].visible = bright > 0.001
	_glows[i].emission = color
	_glows[i].emission_energy_multiplier = 6.0 * bright


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	for bank: int in 2:
		lit[bank] = state[bank]
	for i: int in PLACES.size():
		_level[i] = 1.0 if lit[_bank(i)] else 0.0
	_show_all()
