class_name MoonControlTelescope
extends Prop
## The refractor. The eyepiece shows a drawn sky, laid out as it stands outside:
## the Earth, a hill with chairs on it, planets, stars. The Earth can be looked
## at as closely as anyone likes. There is one window lit in New York, and it is
## on the same switch as the control room.

const GROUP := &"moon_control_telescope"
const HINT := "[W] [A] [S] [D]  Steer     [E] [Q]  Closer, farther     [1]-[6]  Set positions     [Space]  Take a plate     [F]  Control room lights"
const MOUNT := Vector3(0, 1.8, 0)
const LIGHTS := Vector3(0.27, 1.04, -0.12) # The switch on the pier.
const EYE := Vector3(0, 1.38, -0.86)
const WIDEST := 3.0 # Half the view, in degrees.
const CLOSEST := 0.02
const CITY_CLOSEST := 0.0000024
const ZOOM := 0.52 # Decades a second.
const STEER := 0.85 # Half views a second.
const SWING := 1.7
const EARTH_SIZE := 1.0
const CITY := Vector2(-0.656, 0.652) # New York on the Earth's disk, in the dark.
const HILL := Vector2(171.3, 4.62)
const JUPITER := Vector2(200.0, 28.0)
const SATURN := Vector2(128.0, 22.0)
const PLEIADES := Vector2(95.0, 35.0)
const PLATES := 3
const ECHO := 2.6 # The switch's news has to get there, and the light has to come back.
const LIST: Array[Array] = [["The Earth", 1.35], ["Supper Hill", 2.6], ["Jupiter", 0.4], ["Saturn", 0.1], ["The Pleiades", 1.1], ["New York", 0.2]]

## Where it points, and half the width of the view, in degrees. Plain numbers,
## because a Vector2 is not fine enough for a window in New York.
var az := 175.7
var alt := 10.9
var half := 2.6
## What has been taken and not yet developed, as values for the sky's shader.
var exposed: Array[Dictionary] = []
var is_turned := false

var net: MoonControl

var _sky: ShaderMaterial
var _glass: Node3D
var _station: PropStation
var _tube: Node3D
var _fork: Node3D
var _bat: Node3D
var _title: Label3D
var _read: Label3D
var _power: Label3D
var _motor: AudioStreamPlayer3D
var _oculus: ShaderMaterial
var _lamp := 1.0
var _swing: Tween
var _saw_hill := false
var _named := ""


static func values_into(look: ShaderMaterial, values: Dictionary) -> void:
	for id: String in values:
		var value: Variant = values[id]
		if value is Array:
			value = Vector3(value[0], value[1], value[2]) if (value as Array).size() == 3 else Vector2(value[0], value[1])
		look.set_shader_parameter(id, value)


static func pictures_into(look: ShaderMaterial) -> void:
	const OURS := "res://art/textures/moon_control/"
	for one: Array in [["earth_day", "res://art/textures/moon/earth.jpg"], ["city_lights", "res://art/textures/museum_city_lights/color.jpg"], ["coast", OURS + "new_york_coast.webp"],
			["towers", OURS + "new_york_towers.webp"], ["window", OURS + "new_york_window.webp"], ["chairs", OURS + "chairs.webp"], ["jupiter", "res://art/textures/museum_jupiter/color.jpg"]]:
		look.set_shader_parameter(one[0], load(one[1]))


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_make_tube()
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://game/props/moon/control_eyepiece.gdshader")
	_sky.render_priority = 120
	pictures_into(_sky)
	_station = station("Look through the telescope", HINT, Vector3(0.34, 0.4, 0.4), EYE, EYE + Vector3(0, 0.02, -0.06), EYE + Vector3(0, 0.2, 1))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_glass = pivot(Vector3.ZERO, _station.view)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.3, 0.62) # Wider than any screen, a quarter of a meter away.
	sheet.material = _sky
	var shown := part(sheet, Vector3(0, 0, -0.25), _glass)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 0.0
	_sky.set_shader_parameter(&"sheet", sheet.size / 2.0 / 0.1033)
	_title = _note(Vector3(0, -0.108, -0.25), 0.0068, Color("d8d2bc"))
	_read = _note(Vector3(-0.155, -0.1, -0.25), 0.0052, Color("d06a4a"))
	_power = _note(Vector3(0.155, -0.1, -0.25), 0.0052, Color("d06a4a"))
	_glass.hide()
	_station.began.connect(func() -> void:
		_glass.show()
		_named = ""
		_saw_hill = false
		MoonBase.enter(self, "telescope")
		_show())
	_station.finished.connect(func() -> void:
		_glass.hide()
		_motor.stop())
	_motor = loop("loop_moon_control_turret", MOUNT, -14.0, 12.0)
	var spare := handle("Turn the control room lights on or off", Vector3(0.12, 0.22, 0.12), LIGHTS + Vector3(0, 0, -0.03), func(_who: Player) -> void: _switch_lights())
	spare.name = "Lights"
	_bat = pivot(LIGHTS + Vector3(0, 0, -0.057))
	MoonControlParts.add(self, "bat", Vector3.ZERO, _bat, 1.5)
	FloorManager.when_complete(func() -> void:
		net = MoonControl.of(self)
		if net != null:
			_lamp = 1.0 if net.lights else 0.0
			_show_switch()
			net.changed.connect(_on_changed))
	_show()


func capture() -> Variant:
	return {"at": [az, alt, half], "exposed": exposed}


func restore(state: Variant) -> void:
	var at: Array = state.get("at", [175.7, 10.9, 2.6])
	az = at[0]
	alt = at[1]
	half = maxf(at[2], CITY_CLOSEST)
	exposed.assign(state.get("exposed", []))
	_show()


## Points it at once, and shows it.
func look_to(new_az: float, new_alt: float, new_half: float) -> void:
	if _swing != null:
		_swing.kill()
		_swing = null
	_point(new_az, new_alt, new_half)


func _point(new_az: float, new_alt: float, new_half: float) -> void:
	az = new_az
	alt = new_alt
	half = new_half
	_show()


func earth() -> Vector2:
	return MoonControl.bearing(net.earth() if net != null else MoonBase.EARTH_AT)


## The lit window, as [compass degrees, degrees up].
func city() -> Array[float]:
	var at := earth()
	return [float(at.x) + CITY.x * EARTH_SIZE / cos(deg_to_rad(at.y)), float(at.y) + CITY.y * EARTH_SIZE]


## Turns to one of the set positions, counting from 0.
func turn_to(line: int) -> void:
	var at := [earth(), HILL + Vector2(0, 0.7), JUPITER, SATURN, PLEIADES, Vector2(city()[0], city()[1])][line] as Vector2
	var from := [az, alt, log(half)]
	var to := [az + wrapf(at.x - az, -180.0, 180.0), float(at.y), log(float(LIST[line][1]))]
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(func(t: float) -> void:
		var back := maxf(sin(t * PI) * 0.8, 0.0) # Out a little on the way, to see where it goes.
		_point(lerpf(from[0], to[0], t), lerpf(from[1], to[1], t), minf(exp(lerpf(from[2], to[2], t) + back), WIDEST)), 0.0, 1.0, SWING).set_trans(Tween.TRANS_SINE)
	if not _motor.playing:
		_motor.play()


## Exposes a plate of what the eyepiece shows.
func take_plate() -> void:
	if exposed.size() >= PLATES:
		Captions.say(self, "The plate holder is full. Develop the plates first.")
		return
	exposed.append(values())
	sound("moon_control_shutter", EYE, -2.0)
	Captions.say(self, "Plate %d of %d exposed." % [exposed.size(), PLATES])
	var tween := create_tween()
	tween.tween_property(_glass, "position:y", 0.4, 0.0)
	tween.tween_interval(0.28)
	tween.tween_property(_glass, "position:y", 0.0, 0.0)


## Everything the sky's shader needs to draw this view, in a form that can be saved.
func values() -> Dictionary:
	var home := earth()
	var place := city()
	var to_us := net.earth() if net != null else MoonBase.EARTH_AT.normalized()
	var right := to_us.cross(Vector3.UP).normalized()
	var base := MoonBase.of(self)
	var made := {"half_view": half, "aim": [az, alt], "earth_from": _from(home.x, home.y), "city_from": _from(place[0], place[1]), "jupiter_from": _from(JUPITER.x, JUPITER.y),
		"saturn_from": _from(SATURN.x, SATURN.y), "pleiades_from": _from(PLEIADES.x, PLEIADES.y), "hill_from": _from(HILL.x, HILL.y), "lamp": _lamp, "turned": 1.0 if is_turned else 0.0,
		"sun": [MoonBase.SUN_AT.dot(right), MoonBase.SUN_AT.dot(right.cross(to_us)), -MoonBase.SUN_AT.dot(to_us)], "day": base.daylight if base != null else 1.0}
	return made


func _from(at_az: float, at_alt: float) -> Array:
	return [clampf(wrapf(at_az - az, -180.0, 180.0) * cos(deg_to_rad(at_alt)) / half, -1e6, 1e6), clampf((at_alt - alt) / half, -1e6, 1e6)]


func _switch_lights() -> void:
	if net != null:
		net.set_lights(not net.lights)
		sound("moon_control_toggle", LIGHTS, -8.0)


func _on_changed(what: StringName) -> void:
	if what != &"lights":
		return
	_show_switch()
	var now := 1.0 if net.lights else 0.0
	get_tree().create_timer(ECHO).timeout.connect(func() -> void:
		if not is_inside_tree() or net == null or now != (1.0 if net.lights else 0.0):
			return
		_lamp = now
		_show())


func _show_switch() -> void:
	_bat.rotation = Vector3(0.45 if net.lights else -0.45, PI, 0)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	var wheel := event as InputEventMouseButton
	if key != null and key.pressed and not key.echo:
		var line := key.physical_keycode - KEY_1
		if line >= 0 and line < LIST.size():
			turn_to(line)
		elif key.physical_keycode == KEY_SPACE:
			take_plate()
		elif key.physical_keycode == KEY_F:
			_switch_lights()
	elif wheel != null and wheel.pressed and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom(0.16 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -0.16)


## Closer by so many decades. Only New York is worth going all the way in for.
func _zoom(decades: float) -> void:
	var place := city()
	var off: float = Vector2(wrapf(az - place[0], -180.0, 180.0), alt - place[1]).length()
	var limit := CITY_CLOSEST if off < 0.012 or off < half * 0.8 else CLOSEST
	half = clampf(half * pow(10.0, -decades), limit, WIDEST)


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var push := _station.stick()
	var closer := (1.0 if _station.is_held() and not Input.is_physical_key_pressed(KEY_SPACE) else 0.0) - (1.0 if Input.is_action_pressed(&"extra") else 0.0)
	var busy := push != Vector2.ZERO or closer != 0.0
	if busy and _swing != null:
		_swing.kill()
		_swing = null
	var speed := STEER * half * delta * (0.3 if Input.is_action_pressed(&"sprint") else 1.0)
	az = fposmod(az + push.x * speed / cos(deg_to_rad(alt)), 360.0)
	alt = clampf(alt - push.y * speed, 0.5, 80.0)
	if closer != 0.0:
		_zoom(closer * ZOOM * delta)
	if closer > 0.0 and half < 0.4: # The old clockwork helps a little, close to the city.
		var place := city()
		var off := Vector2(wrapf(place[0] - az, -180.0, 180.0), place[1] - alt)
		if off.length() < half * 1.6 or off.length() < 0.012:
			var pull := 1.0 - exp(-3.2 * delta)
			az += (place[0] - az) * pull
			alt += (place[1] - alt) * pull
	var moving := busy or (_swing != null and _swing.is_running())
	if moving != _motor.playing:
		_motor.playing = moving
	if moving:
		_show()
		_name_it()


func _show() -> void:
	if _sky == null:
		return
	values_into(_sky, values())
	_read.text = "%05.1f  +%04.1f" % [az, alt]
	_power.text = _power_of(half)
	var yaw := clampf(wrapf(az - 180.0, -180.0, 180.0), -34.0, 34.0)
	_fork.rotation.y = -deg_to_rad(yaw)
	_tube.rotation = Vector3(-deg_to_rad(33.0 + alt * 0.35), -deg_to_rad(yaw), 0)
	_oculus.set_shader_parameter(&"tube_way", _tube.basis.z)


## The magnification, to two figures.
func _power_of(view: float) -> String:
	var power := 104.0 / view
	var step := pow(10.0, floorf(log(power) / log(10.0)) - 1.0)
	var digits := str(roundi(roundf(power / step) * step))
	var text := ""
	while digits.length() > 3:
		text = "," + digits.right(3) + text
		digits = digits.left(-3)
	return digits + text + " x"


## Writes under the view what is in the middle of it.
func _name_it() -> void:
	var at := Vector2(az, alt)
	var place := city()
	var off_city := Vector2(wrapf(place[0] - az, -180.0, 180.0), place[1] - alt).length()
	var found := ""
	if half < 0.00001 and off_city < 0.00001:
		found = "New York"
		MoonBase.enter(self, "new_york")
	elif half < 0.12 and off_city < 0.012:
		found = "New York"
	elif absf(wrapf(at.x - HILL.x, -180.0, 180.0)) < 2.2 and absf(at.y - HILL.y - 0.4) < 1.0:
		found = "Supper Hill"
	elif at.distance_to(earth()) < 1.0:
		found = "The Earth"
	elif at.distance_to(JUPITER) < maxf(half, 0.3):
		found = "Jupiter"
	elif at.distance_to(SATURN) < maxf(half, 0.3):
		found = "Saturn"
	elif at.distance_to(PLEIADES) < maxf(half, 0.6):
		found = "The Pleiades"
	if found == _named:
		return
	if _named == "Supper Hill": # Once it has been looked at and left, one chair is found to look back.
		is_turned = true
	_named = found
	_title.text = found


func _note(at: Vector3, tall: float, color: Color) -> Label3D:
	var label := words("", tall, at, color, "typed", _glass)
	label.no_depth_test = true
	label.render_priority = 122
	label.shaded = false
	return label


func _make_tube() -> void:
	_fork = pivot(Vector3.ZERO)
	MoonControlParts.add(self, "fork", Vector3.ZERO, _fork, 1.0, "telescope")
	_tube = pivot(MOUNT)
	MoonControlParts.add(self, "tube", Vector3.ZERO, _tube, 1.0, "telescope")
	var hole := pivot(Vector3(0, 2.9 - 0.012, 0))
	_oculus = ShaderMaterial.new()
	_oculus.shader = load("res://game/props/moon/control_dome.gdshader")
	_oculus.set_shader_parameter(&"mount", MOUNT - hole.position)
	var disk := CylinderMesh.new()
	disk.top_radius = 1.9
	disk.bottom_radius = 1.9
	disk.height = 0.004
	disk.radial_segments = 48
	disk.rings = 0
	disk.material = _oculus
	part(disk, Vector3.ZERO, hole)
	MoonControlParts.add(self, "ring", Vector3.ZERO, hole, 1.0, "dome")
