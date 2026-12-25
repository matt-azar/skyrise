class_name MoonRoverPanel
extends Node3D
## The rover's instruments: a chart that moves under a marker, a needle to a beacon, speed,
## distance, the course clock and the last leap. Counted in the dots of panel.png.

const ART := "res://art/textures/moon_rover/"
const SIZE := Vector2(1280, 816)
const DOT := 0.66 / 1280.0
const SPAN := 600.0 # Meters across the chart.
const NEAR := 0.3 # How much of the chart shows close up.
const AMBER := Color("ffb347")

var near := true

var _chart := StandardMaterial3D.new()
var _face := StandardMaterial3D.new()
var _marker: Node3D
var _fast: Node3D
var _bearing: Node3D
var _beacon: Label3D
var _range: Label3D
var _clock: Label3D
var _odometer: Label3D
var _leap: Label3D
var _zoom := NEAR
var _switches: Array[Node3D] = []


## `prop` makes the parts, as any prop does.
func build(prop: Prop) -> void:
	prop.rounded(Vector3(0.70, 0.46, 0.09), 0.02, Vector3(0, 0, -0.05), "#e3e4de r0.5", self)
	_face.albedo_texture = load(ART + "panel.png")
	_face.roughness = 0.55
	_face.emission_enabled = true
	_face.emission_texture = _face.albedo_texture
	_face.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_face.emission = Color("ffd9a6")
	_face.emission_energy_multiplier = 0.06
	_quad(prop, SIZE * DOT, Vector2(640, 408), _face, -0.0035)
	_chart.albedo_texture = load(ART + "chart.png")
	_chart.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # A film with a bulb behind it.
	_chart.albedo_color = Color(0.86, 0.84, 0.78)
	_chart.texture_repeat = false
	_quad(prop, Vector2(632, 632) * DOT, Vector2(360, 414), _chart, 0.0005)
	_marker = prop.pivot(_at(360, 414, 0.003), self)
	prop.part(Shapes.prism(PackedVector2Array([Vector2(0, 0.015), Vector2(0.0095, -0.011), Vector2(0, -0.005), Vector2(-0.0095, -0.011)]), 0.001, Blocks.material("#e0531a r0.6 g1.2")), Vector3.ZERO, _marker)
	_fast = _needle(prop, 850)
	_bearing = _needle(prop, 1110)
	_beacon = _number(prop, 980, 426, 46)
	_range = _number(prop, 851, 518, 46)
	_clock = _number(prop, 1109, 518, 46)
	_odometer = _number(prop, 851, 628, 46)
	_leap = _number(prop, 1109, 628, 46)
	for spot: float in [800, 980, 1150]:
		var knob := prop.pivot(_at(spot, 728), self)
		if spot < 900: # A toggle
			prop.cylinder(0.013, 0.006, Vector3(0, 0, 0.002), "#b4b9bb r0.35 m0.5", knob).rotation.x = PI / 2.0
			var lever := prop.pivot(Vector3(0, 0, 0.004), knob)
			prop.cylinder(0.0045, 0.03, Vector3(0, 0, 0.015), "#c4c9ca r0.3 m0.5", lever).rotation.x = PI / 2.0
			prop.ball(0.0065, Vector3(0, 0, 0.03), "#d2571e r0.5", lever)
			_switches.append(lever)
		else:
			prop.cylinder(0.02, 0.018, Vector3(0, 0, 0.009), "#1b1f1e r0.5", knob).rotation.x = PI / 2.0
			prop.box(Vector3(0.004, 0.018, 0.002), Vector3(0, 0.009, 0.019), "#efeada r0.6", knob)
			_switches.append(knob)


## Where a dot of the picture is, on the face.
func _at(x: float, y: float, out := 0.0) -> Vector3:
	return Vector3((x - SIZE.x / 2.0) * DOT, (SIZE.y / 2.0 - y) * DOT, out)


func spot(x: float, y: float) -> Vector3:
	return _at(x, y, 0.01)


func _quad(prop: Prop, size: Vector2, middle: Vector2, look: Material, out: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = look
	prop.part(quad, _at(middle.x, middle.y, out), self).visibility_range_end = 40.0


func _needle(prop: Prop, x: float) -> Node3D:
	var hub := prop.pivot(_at(x, 226, 0.003), self)
	prop.box(Vector3(0.003, 0.050, 0.001), Vector3(0, 0.017, 0), "#f06a24 r0.5 g0.7", hub)
	prop.cylinder(0.006, 0.003, Vector3.ZERO, "#b4b9bb r0.35 m0.5", hub).rotation.x = PI / 2.0
	return hub


func _number(prop: Prop, x: float, y: float, dots: float) -> Label3D:
	var made := prop.words("", dots * DOT, _at(x, y, 0.002), AMBER, "terminal", self)
	made.visibility_range_end = 8.0
	return made


## Moves the chart and needles to where the rover is. `toward` is the beacon, in the world.
func follow(rover: Node3D, speed: float, toward: Vector3, delta: float) -> void:
	_zoom = lerpf(_zoom, NEAR if near else 1.0, 1.0 - exp(-7.0 * delta))
	var here := rover.global_position - MoonBase.middle
	var middle := Vector2(here.x, here.z) / SPAN + Vector2(0.5, 0.5)
	var shown := middle.lerp(Vector2(0.5, 0.5), smoothstep(NEAR, 1.0, _zoom))
	_chart.uv1_scale = Vector3(_zoom, _zoom, 1)
	_chart.uv1_offset = Vector3(shown.x - _zoom / 2.0, shown.y - _zoom / 2.0, 0)
	var off := (middle - shown) / _zoom * 632.0
	_marker.position = _at(360 + clampf(off.x, -300, 300), 414 + clampf(off.y, -300, 300), 0.003)
	var forward := rover.global_basis.z
	var heading := atan2(forward.x, forward.z)
	_marker.rotation.z = heading + PI
	_fast.rotation.z = deg_to_rad(135.0 - 270.0 * clampf(absf(speed) * 3.6 / 40.0, 0.0, 1.03))
	var way := toward - rover.global_position
	_bearing.rotation.z = lerp_angle(_bearing.rotation.z, atan2(way.x, way.z) - heading, 1.0 - exp(-8.0 * delta))
	_say(_range, "%d" % roundi(Vector2(way.x, way.z).length()))


func numbers(beacon: String, odometer: float, clock: String, leap: float) -> void:
	_say(_beacon, beacon)
	_say(_odometer, "%05.1f" % (odometer / 1000.0))
	_say(_clock, clock)
	_say(_leap, "%.1f" % leap if leap > 0.0 else "-")


func _say(label: Label3D, text: String) -> void:
	if label.text != text: # Setting it draws it afresh.
		label.text = text


func light(on: bool) -> void:
	_face.emission_energy_multiplier = 0.45 if on else 0.06
	_switches[0].rotation.x = -0.45 if on else 0.45


func turn_knob(which: int) -> void:
	_switches[which].rotation.z -= TAU / 8.0
