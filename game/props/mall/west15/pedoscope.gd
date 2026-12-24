extends Prop
## A shoe store X-ray, for looking at feet inside shoes. It shows whatever the
## player is wearing.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const SECONDS := 14.0

var _station: PropStation
var _view: SubViewport
var _bones: Bones
var _hum: AudioStreamPlayer3D
var _left := 0.0
var _glow: OmniLight3D
var _glass: StandardMaterial3D


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(400, 400)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_bones = Bones.new()
	_bones.size = Vector2(400, 400)
	_view.add_child(_bones)
	_glass = StandardMaterial3D.new()
	_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass.albedo_texture = _view.get_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.3)
	quad.material = _glass
	part(quad, Vector3(0, 0.99, 0.0)).rotation.x = -PI / 2.0 + 0.5
	_glow = lamp(Vector3(0, 1.12, 0.08), Color("7dff9a"), 0.0, 0.9)
	_hum = loop("loop_mall_w15_xray", Vector3(0, 0.6, 0), -14.0)
	_station = station("Look at the bones", "[Space]  X-ray      [A] [D]  Wiggle your toes", Vector3(0.5, 0.34, 0.3), Vector3(0, 1.24, 0.12), Vector3(0, 1.33, 0.19), Vector3(0, 0.99, 0.0))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_switch_on())
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			_left = minf(_left, 0.05))


func is_on() -> bool:
	return _left > 0.0


func _switch_on() -> void:
	if _left <= 0.0:
		sound("switch", Vector3(0.25, 1.0, 0.2), -6.0, 0.7)
		_hum.play()
		_bones.worn = Stock.worn
		Captions.say(self, _bones.remark(), 6.0)
		fact("pedoscope")
	_left = SECONDS


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_bones.power = clampf(minf(_left, SECONDS - _left) * 2.0, 0.0, 1.0)
	_bones.wiggle = lerpf(_bones.wiggle, _station.stick().x, 1.0 - exp(-9.0 * delta))
	_glow.light_energy = 0.35 * _bones.power
	if _left <= 0.0:
		_bones.power = 0.0
		_glow.light_energy = 0.0
		_hum.stop()
		sound("switch", Vector3(0.25, 1.0, 0.2), -8.0, 0.6)
	_bones.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The fluorescent screen: two feet from above, toes at the top.
class Bones extends Control:
	const INK := Color("9dffb0")

	var power := 0.0
	var wiggle := 0.0
	var worn := ""

	func remark() -> String:
		match worn:
			"tap": return "Four steel plates, and a pair of feet that would rather be elsewhere."
			"rubber": return "Two feet, two boots, one small fish."
			"clog": return "Feet, wood, and a woodworm on its way out."
			"pump_red": return "Everything has been moved to the front."
			"slipper": return "No nails, no seams. There is a sock in there, folded very small."
			"sneaker_pink": return "Air, mostly."
			"brogue_tan": return "Your feet. And, pressed into the leather, the shape of someone else's."
		return "Your own shoes. There is a dime in the left one. You had wondered."

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("031008"))
		if power <= 0.0:
			return
		var flicker := power * (0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.05))
		draw_circle(Vector2(200, 205), 215.0, Color(0.1, 0.42, 0.2, 0.35 * flicker))
		for side: float in [-1.0, 1.0]:
			_shoe(side, flicker)
			_foot(side, flicker, 1.0)
		if worn == "brogue_tan":
			for side: float in [-1.0, 1.0]:
				_foot(side, flicker * 0.22, 1.13)
		for i: int in 60: # Grain.
			draw_rect(Rect2(randf() * 400.0, randf() * 400.0, 2, 2), Color(INK, 0.16 * flicker))
		draw_arc(Vector2(200, 200), 197.0, 0, TAU, 60, Color("031008"), 26.0)

	func _at(side: float, x: float, y: float) -> Vector2:
		return Vector2(200.0 + side * (88.0 + x), y)

	func _bone(side: float, a: Vector2, b: Vector2, wide: float, bright: float) -> void:
		var from := _at(side, a.x, a.y)
		var to := _at(side, b.x, b.y)
		var tint := Color(INK, 0.62 * bright)
		draw_line(from, to, tint, wide)
		draw_circle(from, wide * 0.62, tint)
		draw_circle(to, wide * 0.56, tint)

	## Bones lie from the big toe inside to the little toe outside.
	func _foot(side: float, bright: float, big: float) -> void:
		var heel := Vector2(-4, 318)
		_bone(side, heel, heel + Vector2(2, -36), 34.0 * big, bright * 0.8)
		_bone(side, Vector2(-8, 262), Vector2(12, 258), 25.0 * big, bright * 0.8)
		_bone(side, Vector2(-16, 236), Vector2(22, 244), 17.0 * big, bright * 0.8)
		for i: int in 5:
			var base := Vector2(-22.0 + i * 12.0, 222.0 + i * 5.0)
			var knuckle := Vector2(-31.0 + i * 16.5, 150.0 + absf(i - 1.0) * 8.0)
			_bone(side, base, knuckle, (13.0 if i == 0 else 7.5) * big, bright)
			var way := Vector2(0, -1).rotated((wiggle * 0.42 + sin(i * 1.4) * 0.04) * (1.0 if i % 2 == 0 else 0.7) * side)
			var from := knuckle + Vector2(0, -11)
			var parts := 2 if i == 0 else 3
			for j: int in parts:
				var long := (24.0 if i == 0 else 16.0 - i * 1.2) * (1.0 - j * 0.2)
				_bone(side, from, from + way * long, ((12.0 if i == 0 else 6.5) - j) * big, bright)
				from += way * (long + 9.0)

	func _shoe(side: float, bright: float) -> void:
		var pointed := worn in ["pump_red", "clog", "brogue_tan"]
		var outline := PackedVector2Array()
		for point: Vector2 in [Vector2(-4, 352), Vector2(-32, 330), Vector2(-28, 260), Vector2(-44, 170), Vector2(-40, 100), Vector2(-14, 40 if pointed else 66), Vector2(18, 74), Vector2(48, 130), Vector2(50, 190), Vector2(32, 260), Vector2(26, 330), Vector2(-4, 352)]:
			outline.append(_at(side, point.x, point.y))
		draw_colored_polygon(outline.slice(0, -1), Color(INK, 0.1 * bright))
		draw_polyline(outline, Color(INK, 0.4 * bright), 5.0, true)
		var solid := Color("e8ffe8", 0.95 * bright)
		match worn:
			"tap":
				for y: float in [128.0, 322.0]:
					var plate := PackedVector2Array()
					for i: int in 16:
						plate.append(_at(side, 2.0 + cos(TAU * i / 16.0) * 34.0, y + sin(TAU * i / 16.0) * (24.0 if y > 200.0 else 30.0)))
					draw_colored_polygon(plate, Color(solid, 0.7 * bright))
			"clog":
				for i: int in 9:
					draw_circle(_at(side, -34.0 + i * 9.5, 176.0 - sin(i * 0.4) * 14.0), 3.0, solid)
			"pump_red":
				draw_line(_at(side, -4, 338), _at(side, -4, 296), solid, 9.0)
			"rubber":
				if side < 0.0:
					draw_arc(_at(side, 8, 118), 12.0, 0.3, TAU - 0.3, 14, solid, 3.0)
					draw_line(_at(side, 20, 118), _at(side, 30, 108), solid, 3.0)
					draw_line(_at(side, 20, 118), _at(side, 30, 128), solid, 3.0)
			"sneaker_pink":
				for i: int in 5:
					draw_arc(_at(side, -2.0, 200.0 + i * 26.0), 15.0, 0, TAU, 20, Color(INK, 0.35 * bright), 2.0)
			"":
				for i: int in 7:
					draw_circle(_at(side, -20.0 + i * 6.0, 336.0 - absf(i - 3.0) * 4.0), 2.6, solid)
				if side < 0.0:
					draw_circle(_at(side, 28, 226), 11.0, solid)
