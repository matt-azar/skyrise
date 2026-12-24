class_name LibMapsSextant
extends Prop
## A sextant on a stand at the window. The arm brings a light down in the mirror
## until it sits on the level line, and the arc then reads how high it stands: the
## North Star, whose height is the city's latitude, or the roof of a real tower
## uptown, whose height follows from how far off it is. The stand is in
## tools/floors/lib_maps.py.

const EYES := Vector3(0, 1.5, -0.12)
const FIELD := 26.0
const CLOSE := 0.12 ## Degrees that count as touching.
const LATITUDE := 40.7625
const UPTOWN := 28.9 ## Degrees that the avenues lean east of north.
## A tower of data/city/buildings.json: x and z from here, and its height, in metres.
const ROOF := Vector3(-354.1, 219.2, -646.0)
const HINT := "[W S] or [Mouse]  Move the arm      [A D]  %s      [Space]  Read the arc      [Esc]  Step back"

var arc := 20.0
var target := 0 ## 0 the North Star, 1 the roof.
var reading := "" ## The last one, for the card.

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
	_card = LibMapsCard.new(400.0)
	add_child(_card)
	_station = station("Look through the sextant", HINT % "The tower uptown", Vector3(0.34, 0.4, 0.4), Vector3(0, 1.45, 0), EYES, EYES + Vector3.FORWARD)
	_station.field_of_view = FIELD
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	set_process(false)
	_show()


func capture() -> Variant:
	return [arc, target]


func restore(state: Variant) -> void:
	arc = float(state[0])
	target = int(state[1])
	_show()


## Degrees the light really stands above the level.
func true_height() -> float:
	if target == 0:
		return LATITUDE
	var from := _eye()
	var way := ROOF - from
	return rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length()))


func _eye() -> Vector3:
	return to_global(EYES)


func _begin() -> void:
	reading = ""
	_layer.visible = true
	_card.visible = true
	_face()
	set_process(true)


func _finish() -> void:
	_layer.visible = false
	_card.visible = false
	set_process(false)


func _face() -> void:
	var way := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(UPTOWN))
	if target == 1:
		way = (ROOF - _eye()) * Vector3(1, 0, 1)
	_station.aim(Transform3D(Basis.looking_at(way), _eye()))
	_station.say_hint(HINT % ("The North Star" if target == 1 else "The tower uptown"))
	_show()


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_move((event as InputEventMouseMotion).screen_relative.y * 0.02 * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		target = 1 - target
		reading = ""
		_face()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		read()


func _process(delta: float) -> void:
	var way := _station.stick().y
	if way != 0.0:
		_move(way * delta * (1.2 if absf(arc - true_height()) < 1.5 else 9.0))


func _move(by: float) -> void:
	arc = clampf(arc + by, -10.0, 90.0)
	_show()


func read() -> void:
	var off := arc - true_height()
	sound("lib_maps_tool", EYES, -14.0)
	if absf(off) > CLOSE:
		reading = "Not yet. The light is %s the line." % ("above" if off < 0.0 else "below")
	elif target == 0:
		reading = "The North Star is %s high. That is our latitude, so the island is where it was yesterday." % degrees(arc)
	else:
		var flat := Vector2(ROOF.x - _eye().x, ROOF.z - _eye().z).length()
		var high := _eye().y + tan(deg_to_rad(arc)) * flat
		reading = "%s. It is %s feet off by the city table, so that roof is %d feet above the street." % [degrees(arc), _comma(int(flat * 3.28084)), roundi(high * 3.28084)]
	_show()


static func degrees(at: float) -> String:
	var minutes := roundi(absf(at) * 60.0)
	return "%s%d° %02d'" % ["-" if at < 0.0 else "", minutes / 60, minutes % 60]


func _comma(number: int) -> String:
	return str(number) if number < 1000 else "%d,%03d" % [number / 1000, number % 1000]


func _show() -> void:
	_arm.rotation.x = -deg_to_rad(arc / 2.0 - 20.0) # A sextant's arm moves half as far as its scale says.
	_look.set_shader_parameter(&"down", (arc - true_height()) / FIELD)
	_look.set_shader_parameter(&"is_star", 1.0 if target == 0 else 0.0)
	_look.set_shader_parameter(&"color", Color("dfe8ff") if target == 0 else Color("ff5a3c"))
	_card.write("The arc reads " + degrees(arc), "The North Star" if target == 0 else "A red light on a tower uptown", "Bring the light down to the line, then read it." if reading.is_empty() else reading)
