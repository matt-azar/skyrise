class_name LibMapsSextant
extends Prop
## A sextant on a stand at the window. Its eyepiece shows the city straight ahead and, in
## the mirror, lights from higher up, which the arm brings down. Turn it until a light is
## over the middle, bring the light to the level line, and the arc then reads how high it
## stands: the North Star, whose height is the city's latitude, or the lit roof of a real
## tower by the park, whose height follows from how far off it is. The stand is in
## tools/floors/lib_maps.py.

const EYES := Vector3(0, 1.5, -0.45) ## Past the sill, so the frame doesn't hide the sides.
const FIELD := 26.0
const CLOSE := 0.12 ## Degrees from the line that count as touching.
const MIDDLE := 1.5 ## Degrees from the middle that count as centered.
const SIDE := 55.0 ## How far it turns, in degrees each way.
const LATITUDE := 40.7625
const UPTOWN := 28.9 ## Degrees that the avenues lean east of north.
## The west edge of a roof of data/city/buildings.json, stepped back as city_builder.gd
## builds it: x and z from the tower, and its height, in meters.
const ROOF := Vector3(103.0, 134.4, -101.0)
const NAMES: Array[String] = ["The North Star", "The roof by the park"]
const TURNING := 26.0 ## Degrees a second.
const LIFTING := 11.0
const HINT := "[A D]  Turn      [W S]  Move the arm      [Mouse]  Both      [Space]  Read the arc      [Esc]  Step back"

var arc := 20.0
var heading := 0.0 ## Degrees to the right of straight out of the window.
var target := -1 ## What is over the middle: 0 the North Star, 1 the roof, -1 nothing.
var reading := "" ## The last one, for the card.

var _read_at := 0.0
var _pace := Vector2.ZERO # A moment to get going, so a tap moves it a little.
var _view: LibMapsEyepiece
var _station: PropStation
var _layer: CanvasLayer
var _look: ShaderMaterial
var _card: LibMapsCard
var _arm: Node3D


func _ready() -> void:
	remember()
	_arm = pivot(Vector3(0, 1.5, -0.05))
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.01, 0.2, 0.022), 0.003, Ironwork.BRASS), Vector3(0.012, -0.09, 0)],
		[Ironwork.box(Vector3(0.018, 0.035, 0.04), 0.004, Ironwork.BRASS), Vector3(0.014, -0.19, 0)],
		[Ironwork.box(Vector3(0.03, 0.03, 0.004), 0.0, "#aebfcc r0.08 m0.9"), Vector3(0, 0.012, 0)],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.006), Vector2(0, 0.008)], Ironwork.BRASS, 16), Transform3D(Basis(Vector3.FORWARD, -PI / 2.0), Vector3(0.016, 0, 0))]]), Vector3.ZERO, _arm)
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.visible = false
	add_child(_layer)
	var glass := ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/maps_sextant.gdshader")
	glass.material = _look
	_layer.add_child(glass)
	_view = LibMapsEyepiece.new()
	_layer.add_child(_view)
	_card = LibMapsCard.new(400.0)
	add_child(_card)
	_station = station("Use the sextant", HINT, Vector3(0.34, 0.4, 0.4), Vector3(0, 1.45, 0), EYES, EYES + Vector3.FORWARD)
	_station.field_of_view = FIELD
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	set_process(false)
	_show()


func capture() -> Variant:
	return [arc, target, heading]


## Before the sextant turned, a save had only the arm and which of the two it was on.
func restore(state: Variant) -> void:
	arc = float(state[0])
	heading = float(state[2]) if (state as Array).size() > 2 else way_to(clampi(int(state[1]), 0, 1)).x
	_show()


## Where a light really is: degrees to the right of straight out, and above the level.
func way_to(light: int) -> Vector2:
	if light == 0:
		return Vector2(-UPTOWN, LATITUDE)
	var way := ROOF - _eye()
	return Vector2(rad_to_deg(atan2(way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))


## Where a light is in the picture, from its middle, in heights of the picture and downward.
func spot_of(light: int) -> Vector2:
	var way := way_to(light)
	var aside := clampf(deg_to_rad(way.x - heading), -1.4, 1.4)
	var up := clampf(deg_to_rad(way.y - arc), -1.4, 1.4)
	return Vector2(tan(aside), -tan(up) / cos(aside)) / (2.0 * tan(deg_to_rad(FIELD / 2.0)))


## Degrees that what is over the middle stands above the level.
func true_height() -> float:
	return way_to(maxi(target, 0)).y


func is_lined_up() -> bool:
	return target >= 0 and absf(arc - true_height()) <= CLOSE


func _eye() -> Vector3:
	return to_global(EYES)


func _begin() -> void:
	reading = ""
	_layer.visible = true
	_card.visible = true
	_show()
	set_process(true)


func _finish() -> void:
	_layer.visible = false
	_card.visible = false
	set_process(false)


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.02 * Settings.mouse_sensitivity
		_move(by.x, by.y)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		read()


func _process(delta: float) -> void:
	var stick := _station.stick()
	for axis: int in 2:
		_pace[axis] = move_toward(_pace[axis], 1.0, delta * 2.0) if stick[axis] != 0.0 else 0.12
	if stick == Vector2.ZERO:
		return
	# Slower where a light is near the middle, or near the line.
	var near := false
	var over := false
	for light: int in 2:
		var off := way_to(light) - Vector2(heading, arc)
		near = near or absf(off.x) < 4.0 and absf(off.y) < FIELD / 2.0
		over = over or absf(off.x) < 6.0 and absf(off.y) < 1.5
	_move(stick.x * _pace.x * delta * (7.0 if near else TURNING), stick.y * _pace.y * delta * (1.2 if over else LIFTING))


## Turns it to the right, and brings what is in the mirror down.
func _move(right: float, down: float) -> void:
	heading = clampf(heading + right, -SIDE, SIDE)
	arc = clampf(arc + down, -10.0, 90.0)
	_show()


func read() -> void:
	sound("lib_maps_tool", EYES, -14.0)
	_read_at = arc
	if target < 0:
		reading = "No light is over the middle of the view."
	elif not is_lined_up():
		reading = "The light is %s the line." % ("above" if arc < true_height() else "below")
	elif target == 0:
		reading = "The North Star is %s above the horizon. That is also the latitude of the city." % degrees(arc)
	else:
		var flat := Vector2(ROOF.x - _eye().x, ROOF.z - _eye().z).length()
		var high := _eye().y + tan(deg_to_rad(arc)) * flat
		reading = "The roof is %s above the level. It is %s feet away, so it stands %d feet above the street." % [degrees(arc), _comma(int(flat * 3.28084)), roundi(high * 3.28084)]
	_show()


static func degrees(at: float) -> String:
	var minutes := roundi(absf(at) * 60.0)
	return "%s%d° %02d'" % ["-" if at < 0.0 else "", minutes / 60, minutes % 60]


func _comma(number: int) -> String:
	return str(number) if number < 1000 else "%d,%03d" % [number / 1000, number % 1000]


func _show() -> void:
	_arm.rotation.x = -deg_to_rad(arc / 2.0 - 20.0) # A sextant's arm moves half as far as its scale says.
	var was := target
	target = -1
	for light: int in 2: # Both only if the mirror shows one of them: the nearer to the line counts.
		var off := (way_to(light) - Vector2(heading, arc)).abs()
		if off.x <= MIDDLE and (target < 0 or off.y < absf(true_height() - arc)):
			target = light
	if target != was or absf(arc - _read_at) > 0.4:
		reading = ""
	if not _station.in_use():
		return
	_station.aim(Transform3D(Basis(Vector3.UP, -deg_to_rad(heading)), _eye()))
	_look.set_shader_parameter(&"star", spot_of(0))
	_look.set_shader_parameter(&"roof", spot_of(1))
	_look.set_shader_parameter(&"lined_up", 1.0 if is_lined_up() else 0.0)
	_view.show_state(heading + UPTOWN, [spot_of(0), spot_of(1)] as Array[Vector2], target, is_lined_up())
	var next := "Turn to the north for the North Star, or to the east for the red light on a roof."
	if is_lined_up():
		next = "The light is on the line. Read the arc."
	elif target >= 0:
		next = "Bring the light %s to the line." % ("down" if arc < true_height() else "up")
	_card.write("The arc reads " + degrees(arc), NAMES[target] if target >= 0 else "", next if reading.is_empty() else reading)
