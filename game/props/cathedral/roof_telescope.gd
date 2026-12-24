class_name CathedralRoofTelescope
extends Prop
## The brass telescope on the parapet. Far off on another roof somebody shows a lamp, in elevens.

const EYES := Vector3(0, 1.5, 0.55)
const OUT := Vector3(0, 1.62, -1.1)
const ZOOMS: Array[float] = [28.0, 12.0, 5.0]
const LAMP := Vector3(-190.0, -34.0, -640.0)
const BLINKS := 11
const SWING := 74.0

var seen := false

var _station: PropStation
var _head: Node3D
var _ring: CanvasLayer
var _aim := Vector2(8, -5)
var _zoom := 0
var _light: MeshInstance3D
var _time := 0.0
var _watched := 0.0


func _ready() -> void:
	remember()
	var body := BowlingAssembly.new()
	var brass := CathedralRoof.BRASS
	body.lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0.06, 0.08), Vector2(0.032, 0.2), Vector2(0.032, 1.2), Vector2(0.05, 1.24), Vector2(0.05, 1.32), Vector2(0, 1.32)], Vector3.ZERO, "#1d3a2c r0.5 m0.4")
	part(body.build(), Vector3.ZERO)
	_head = pivot(Vector3(0, 1.46, 0))
	var glass := BowlingAssembly.new()
	glass.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.03), Vector2(0.024, 0.045), Vector2(0.024, 0.2), Vector2(0.03, 0.2), Vector2(0.03, 0.42), Vector2(0.036, 0.42), Vector2(0.036, 0.45)], Vector3(0, 0, 0.5), brass, Vector3(-90, 0, 0), 20)
	glass.lathe([Vector2(0.035, 0), Vector2(0.04, 0.02), Vector2(0.041, 0.5), Vector2(0.05, 0.52), Vector2(0.05, 0.6), Vector2(0.044, 0.6), Vector2(0.044, 0.57), Vector2(0, 0.57)], Vector3(0, 0, 0.06), "#1f3f94 r0.5", Vector3(-90, 0, 0), 20)
	glass.box(Vector3(0.012, 0.16, 0.05), Vector3(-0.05, -0.07, 0), brass)
	glass.box(Vector3(0.012, 0.16, 0.05), Vector3(0.05, -0.07, 0), brass)
	part(glass.build(), Vector3.ZERO, _head)
	_light = part(Shapes.sphere(Vector3.ONE * 2.6, Blocks.material("#ffc477 g6"), 10), LAMP)
	_light.visibility_range_end = 0.0
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.hide()
	_show_aim()
	_station = station("Look over the city", "[Mouse]  Turn      [Space]  Closer, wider      [Esc]  Step away", Vector3(0.3, 0.34, 1.0), Vector3(0, 1.46, 0.05), EYES, EYES + Vector3.FORWARD)
	_station.field_of_view = ZOOMS[0]
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % ZOOMS.size()
			sound("cathedral_roof_tool", EYES, -12.0, 1.4)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	set_process(false)


func capture() -> Variant:
	return seen


func restore(state: Variant) -> void:
	seen = bool(state)


func _begin() -> void:
	_zoom = 0
	_station.field_of_view = ZOOMS[0]
	_show_aim()
	set_process(true)
	await get_tree().create_timer(0.35, false).timeout
	if _station.in_use() and _ring == null:
		_ring = MobyMastheadKit.eyepiece(self)


func _finish() -> void:
	set_process(false)
	_light.hide()
	if _ring != null:
		_ring.queue_free()
		_ring = null


## True while the lamp is in the glass, closer than the first eyepiece.
func sees() -> bool:
	var way := (_light.global_position - _station.view.global_position).normalized()
	return _station.field_of_view < 20.0 and way.angle_to(-_station.view.global_basis.z) < deg_to_rad(_station.field_of_view) * 0.45


func _process(delta: float) -> void:
	_station.field_of_view = lerpf(_station.field_of_view, ZOOMS[_zoom], 1.0 - exp(-9.0 * delta))
	turn(Vector2(-_station.stick().x, -_station.stick().y) * delta * _station.field_of_view * 1.1)
	_time = fmod(_time + delta, BLINKS * 0.7 + 3.5)
	_light.visible = _time < BLINKS * 0.7 and fmod(_time, 0.7) < 0.34
	if sees():
		_watched += delta
		if _watched > 6.0 and not seen:
			seen = true
			fact("cathedral_far_lamp")
			Captions.say(self, "A lamp on a far roof. Eleven, and then a wait, as if for one more.", 5.0)


func turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -SWING, SWING), clampf(_aim.y + by.y, -50.0, 20.0))
	_show_aim()


## Turns it to look straight at a place given from the prop.
func point_at(place: Vector3) -> void:
	var way := (place - OUT).normalized()
	_aim = Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(asin(way.y)))
	turn(Vector2.ZERO)


## The camera looks from just past the parapet, so that no stone is ever in the way.
func _show_aim() -> void:
	_head.rotation = Vector3(deg_to_rad(_aim.y) * 0.5, deg_to_rad(_aim.x) * 0.7, 0)
	if _station != null and _station.in_use():
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)), OUT))
