class_name MoonControlTelescope
extends Prop
## The refractor. The eyepiece shows a drawn sky, laid out as it stands outside:
## the Earth, a hill with chairs on it, planets, stars. The Earth can be looked
## at as closely as anyone likes. There is one window lit in New York, and it is
## on the same switch as the control room.

const GROUP := &"moon_control_telescope"
const HINT := "[W] [A] [S] [D]  Steer     [E] [Q]  Closer, farther     [1]-[6]  Peg's list     [Space]  Take a plate     [F]  Control room lights"
const MOUNT := Vector3(0, 1.8, 0)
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
const POWERS: Array[Array] = [[0.9, "40 x"], [0.3, "100 x"], [0.1, "300 x"], [0.03, "1,000 x"], [0.003, "10,000 x"], [0.0003, "THE DIAL STOPS HERE"], [0.00002, "ED, WHAT DID YOU DO"], [0.0, "NEVER MIND.  LOOK"]]
const LIST: Array[Array] = [["The Earth", 1.35], ["Supper Hill", 2.6], ["Jupiter", 0.4], ["Saturn", 0.1], ["The Pleiades", 1.1], ["", 0.0]]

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
	var spare := handle("Control room lights", Vector3(0.12, 0.2, 0.12), Vector3(0.3, 1.1, -0.18), func(_who: Player) -> void: _switch_lights())
	spare.name = "Lights"
	rounded(Vector3(0.09, 0.14, 0.05), 0.01, Vector3(0.3, 1.1, -0.16), "#e9ebe5 r0.5")
	box(Vector3(0.014, 0.014, 0.04), Vector3(0.3, 1.1, -0.2), "#d2571e r0.5")
	for i: int in 2:
		words(["LIGHTS", "NEXT DOOR"][i], 0.012, Vector3(0.3, 1.145 - i * 0.09, -0.186), Color("2a2d2e"), "sign").rotation.y = PI
	FloorManager.when_complete(func() -> void:
		net = MoonControl.of(self)
		if net != null:
			_lamp = 1.0 if net.lights else 0.0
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


## Turns to a line of Peg's list, counting from 0.
func turn_to(line: int) -> void:
	var at := [earth(), HILL + Vector2(0, 0.7), JUPITER, SATURN, PLEIADES][line] as Vector2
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
		Captions.say(self, "The holder is full. The trays are by the wall.")
		return
	exposed.append(values())
	sound("moon_control_shutter", EYE, -2.0)
	Captions.say(self, "Plate exposed. It wants developing.")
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
		sound("moon_control_toggle", Vector3(0.3, 1.1, -0.2), -8.0)


func _on_changed(what: StringName) -> void:
	if what != &"lights":
		return
	var now := 1.0 if net.lights else 0.0
	get_tree().create_timer(ECHO).timeout.connect(func() -> void:
		if not is_inside_tree() or net == null or now != (1.0 if net.lights else 0.0):
			return
		_lamp = now
		_show())


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	var wheel := event as InputEventMouseButton
	if key != null and key.pressed and not key.echo:
		var line := key.physical_keycode - KEY_1
		if line >= 0 and line < 5:
			turn_to(line)
		elif line == 5:
			Captions.say(self, "\"6. Home. It is on the Earth somewhere, on the dark side, by the water. Keep going closer.\"")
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
	for one: Array in POWERS:
		if half >= one[0]:
			_power.text = one[1]
			break
	var yaw := clampf(wrapf(az - 180.0, -180.0, 180.0), -34.0, 34.0)
	_tube.rotation = Vector3(-deg_to_rad(33.0 + alt * 0.35), -deg_to_rad(yaw), 0)
	_oculus.set_shader_parameter(&"tube_way", _tube.basis.z)


## Writes under the view what is in the middle of it.
func _name_it() -> void:
	var at := Vector2(az, alt)
	var place := city()
	var off_city := Vector2(wrapf(place[0] - az, -180.0, 180.0), place[1] - alt).length()
	var found := ""
	if half < 0.00001 and off_city < 0.00001:
		found = "Somebody else's telescope"
		MoonBase.enter(self, "new_york")
	elif half < 0.0004 and off_city < 0.0003:
		found = "One light on, 69 floors up"
	elif half < 0.12 and off_city < 0.012:
		found = "New York"
	elif absf(wrapf(at.x - HILL.x, -180.0, 180.0)) < 2.2 and absf(at.y - HILL.y - 0.4) < 1.0:
		found = "Supper Hill"
	elif at.distance_to(earth()) < 1.0:
		found = "The Earth. Half of it is asleep"
	elif at.distance_to(JUPITER) < maxf(half, 0.3):
		found = "Jupiter, and four of its moons"
	elif at.distance_to(SATURN) < maxf(half, 0.3):
		found = "Saturn"
	elif at.distance_to(PLEIADES) < maxf(half, 0.6):
		found = "The Pleiades. Most people count six"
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
	const ENAMEL := "#dfe2dc r0.4"
	const METAL := "#b4b9bb r0.38 m0.75"
	const ORANGE := "#d2571e r0.5"
	_tube = pivot(MOUNT)
	var barrel := pivot(Vector3.ZERO, _tube)
	barrel.rotation.x = PI / 2.0 # A lathe stands up; the tube lies along +Z.
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.72), Vector2(0.10, -0.72), Vector2(0.115, -0.69), Vector2(0.115, -0.56), Vector2(0.135, -0.52), Vector2(0.135, -0.22),
			Vector2(0.17, -0.18), Vector2(0.17, 2.0)]), Blocks.material(ENAMEL), 32), Vector3.ZERO, barrel)
	for ring: Array in [[-0.24, 0.05, ORANGE, 0.142], [-0.13, 0.05, METAL, 0.182], [0.35, 0.06, METAL, 0.184], [1.0, 0.04, ORANGE, 0.176], [-0.70, 0.03, METAL, 0.122]]:
		cylinder(ring[3], ring[1], Vector3(0, ring[0], 0), ring[2], barrel)
	cylinder(0.05, 0.2, Vector3(0, -0.8, 0), METAL, barrel)
	cylinder(0.062, 0.04, Vector3(0, -0.76, 0), "#2a2d2e r0.6", barrel)
	# The finder on top, and the eyepiece turned up to where an eye can be.
	var finder := pivot(Vector3(0, 0.235, -0.1), _tube)
	cylinder(0.03, 0.6, Vector3.ZERO, "#8fa392 r0.45", finder).rotation.x = PI / 2.0
	cylinder(0.036, 0.05, Vector3(0, 0, 0.3), METAL, finder).rotation.x = PI / 2.0
	cylinder(0.02, 0.08, Vector3(0, 0, -0.33), "#2a2d2e r0.6", finder).rotation.x = PI / 2.0
	for z: float in [-0.13, 0.15]:
		box(Vector3(0.02, 0.09, 0.03), Vector3(0, -0.05, z), METAL, finder)
	var bend := pivot(Vector3(0, 0, -0.92), _tube)
	rounded(Vector3(0.105, 0.105, 0.12), 0.02, Vector3.ZERO, "#2a2d2e r0.6", bend)
	cylinder(0.026, 0.11, Vector3(0, 0.1, 0), METAL, bend)
	cylinder(0.034, 0.03, Vector3(0, 0.155, 0), "#101112 r0.5", bend)
	for side: float in [-1.0, 1.0]: # Focus
		cylinder(0.022, 0.03, Vector3(side * 0.135, 0, -0.62), ORANGE, _tube).rotation.z = PI / 2.0
		cylinder(0.19, 0.035, Vector3(side * 0.215, 0, 0.08), METAL, _tube).rotation.z = PI / 2.0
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
	part(Shapes.lathe(PackedVector2Array([Vector2(1.86, -0.05), Vector2(2.03, -0.05), Vector2(2.03, 0.012), Vector2(1.86, 0.012), Vector2(1.86, -0.05)]), Blocks.material(METAL), 48), Vector3.ZERO, hole)
	for i: int in 24: # The rollers it turns on.
		var turn := TAU * i / 24.0
		box(Vector3(0.05, 0.03, 0.07), Vector3(sin(turn) * 1.945, -0.062, cos(turn) * 1.945), ORANGE if i % 6 == 0 else "#2a2d2e r0.6", hole).rotation.y = turn
