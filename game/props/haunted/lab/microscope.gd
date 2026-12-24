class_name HauntedMicroscope
extends Prop
## The doctor's microscope and five slides: a tear, dust, a moth's wing, cellar
## water, and something he could not name.

const SLIDES: Array[Array] = [
	["Dust, from the parlor", "It has furniture in it."],
	["Moth, wing of", "Each scale has a small M on it."],
	["Tear, my own", "Salt, mostly. The rest is on page four."],
	["Cellar water", "Two of them are waltzing."],
	["Unknown", "It was looking first."],
]

var slide := 0
var _station: PropStation
var _layer: CanvasLayer
var _eye: Eye


func _ready() -> void:
	_station = station("Look into the microscope", "[A] [D]  Change slides      [W] [S]  Focus", Vector3(0.28, 0.45, 0.34), Vector3(0, 0.2, 0), Vector3(0, 0.5, 0.14), Vector3(0, 0.1, 0))
	_station.name = "Eyepiece"
	_station.began.connect(_look_in)
	_station.finished.connect(func() -> void:
		if _layer != null:
			_layer.queue_free()
			_layer = null)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			put_in(slide + 1)
		elif event.is_action_pressed(&"left"):
			put_in(slide - 1))


func _look_in() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)
	_eye = Eye.new()
	_eye.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_eye)
	put_in(slide)


func put_in(which: int) -> void:
	slide = posmod(which, SLIDES.size())
	sound("click", Vector3(0, 0.15, 0), -14.0, 1.5)
	if _layer != null:
		_eye.slide = slide
		_eye.focus = 0.0
		_eye.goal = 1.0
		Captions.say(self, "%s. %s" % SLIDES[slide], 6.0)
	fact("haunted_lab_slide_%d" % (slide + 1))


func _process(delta: float) -> void:
	if _layer != null:
		_eye.goal = clampf(_eye.goal - _station.stick().y * delta * 0.7, 0.25, 1.0)
		_eye.focus = move_toward(_eye.focus, _eye.goal, delta * 0.9)
		_eye.time += delta
		_eye.queue_redraw()


## The round view, drawn by hand.
class Eye extends Control:
	const WATER: Array[Color] = [Color("d9cfa8"), Color("d8c8a4"), Color("c4d8e0"), Color("b8ccaa"), Color("20241c")]
	const LINE := Color("2a2018")

	var slide := 0
	var focus := 0.0
	var goal := 1.0
	var time := 0.0
	var _dice := RandomNumberGenerator.new()

	func _draw() -> void:
		var middle := size / 2.0
		var radius := minf(size.x, size.y) * 0.44
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		draw_circle(middle, radius, WATER[slide], true, -1.0, true)
		# Out of focus, everything is drawn faintly several times, apart.
		var blur := (1.0 - focus) * 0.12
		var times := 1 if blur < 0.004 else 5
		for i: int in times:
			var off := Vector2.from_angle(TAU * i / 5.0) * blur * radius if times > 1 else Vector2.ZERO
			draw_set_transform(middle + off, 0.0, Vector2.ONE * radius)
			_dice.seed = 40 + slide
			_picture(1.0 if times == 1 else 0.3)
		draw_set_transform(Vector2.ZERO)
		for i: int in 14: # The lens darkens toward its edge.
			draw_arc(middle, radius * (1.0 - i * 0.011), 0, TAU, 90, Color(0, 0, 0, 0.42 * pow(1.0 - i / 14.0, 1.5)), radius * 0.013, true)
		draw_arc(middle, radius * 1.45, 0, TAU, 90, Color.BLACK, radius * 0.9)

	func _ink(alpha: float, color := LINE) -> Color:
		return Color(color, color.a * alpha)

	func _picture(alpha: float) -> void:
		match slide:
			0: _dust(alpha)
			1: _wing(alpha)
			2: _tear(alpha)
			3: _pond(alpha)
			4: _unknown(alpha)

	## Tiny chairs, a sofa, a lamp and a grandfather clock, with fluff.
	func _dust(alpha: float) -> void:
		for i: int in 34:
			var at := Vector2(_dice.randf_range(-0.85, 0.85), _dice.randf_range(-0.85, 0.85))
			var bend := Vector2.from_angle(_dice.randf() * TAU) * 0.13
			draw_polyline(PackedVector2Array([at, at + bend * 0.5 + bend.orthogonal() * 0.35 * sin(time * 0.4 + i), at + bend]), _ink(alpha * 0.35), 0.005)
		var red := Color("7a3a34")
		_furniture([Rect2(-0.2, -0.02, 0.4, 0.1), Rect2(-0.24, -0.08, 0.06, 0.18), Rect2(0.18, -0.08, 0.06, 0.18), Rect2(-0.19, -0.14, 0.38, 0.13)], Vector2(-0.18, 0.18), 0.35 + 0.05 * sin(time * 0.3), red, alpha)
		_furniture([Rect2(-0.06, 0, 0.12, 0.03), Rect2(-0.06, -0.15, 0.02, 0.26), Rect2(0.04, 0, 0.02, 0.11), Rect2(-0.06, -0.15, 0.03, 0.1)], Vector2(0.38, -0.26), -0.6 + 0.08 * sin(time * 0.5), Color("5a4326"), alpha)
		_furniture([Rect2(-0.06, 0, 0.12, 0.03), Rect2(0.04, -0.15, 0.02, 0.26), Rect2(-0.06, 0, 0.02, 0.11)], Vector2(0.42, 0.3), 1.9 + 0.06 * sin(time * 0.4), Color("5a4326"), alpha)
		_furniture([Rect2(-0.045, -0.2, 0.09, 0.4), Rect2(-0.065, -0.24, 0.13, 0.1), Rect2(-0.06, 0.17, 0.12, 0.05)], Vector2(-0.45, -0.32), 0.9, Color("4a301c"), alpha)

	func _furniture(shapes: Array, at: Vector2, way: float, color: Color, alpha: float) -> void:
		for shape: Rect2 in shapes:
			var corners := PackedVector2Array()
			for corner: Vector2 in [shape.position, shape.position + Vector2(shape.size.x, 0), shape.end, shape.position + Vector2(0, shape.size.y)]:
				corners.append(corner.rotated(way) + at)
			draw_colored_polygon(corners, Color(color, alpha))
			corners.append(corners[0])
			draw_polyline(corners, _ink(alpha), 0.006)

	func _wing(alpha: float) -> void:
		for row: int in range(-8, 9):
			for column: int in range(-7, 8):
				var at := Vector2(column * 0.15 + (0.075 if posmod(row, 2) == 1 else 0.0), -row * 0.115 + 0.02 * sin(time * 0.8 + column * 0.5))
				if at.length() > 1.05:
					continue
				var tone := 0.5 + 0.5 * sin(row * 0.9 + column * 0.6)
				var color := Color("a8814e").lerp(Color("5a4a68"), tone)
				var shape := PackedVector2Array([at + Vector2(-0.07, 0.1), at + Vector2(-0.078, -0.05), at + Vector2(-0.04, -0.085), at + Vector2(0, -0.07), at + Vector2(0.04, -0.085), at + Vector2(0.078, -0.05), at + Vector2(0.07, 0.1)])
				draw_colored_polygon(shape, Color(color, alpha))
				draw_polyline(shape, _ink(alpha * 0.8), 0.005)
				draw_polyline(PackedVector2Array([at + Vector2(-0.024, 0.03), at + Vector2(-0.024, -0.03), at + Vector2(0, 0.0), at + Vector2(0.024, -0.03), at + Vector2(0.024, 0.03)]), _ink(alpha * 0.7, Color("f0dca8")), 0.007)

	## Salt in ferns and little crosses.
	func _tear(alpha: float) -> void:
		for i: int in 9:
			var root := Vector2.from_angle(TAU * i / 9.0 + 0.2) * 0.95
			var way := -root.normalized()
			_fern(root, way.rotated(0.22 * sin(i * 2.0)), 0.62 + 0.1 * sin(i * 1.7), 3, alpha)
		for i: int in 12:
			var at := Vector2.from_angle(_dice.randf() * TAU) * _dice.randf() * 0.32
			var wide := _dice.randf_range(0.02, 0.055)
			draw_rect(Rect2(at - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), _ink(alpha * 0.8, Color("f4fafc")))
			draw_rect(Rect2(at - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), _ink(alpha * 0.6, Color("3a5a70")), false, 0.005)

	func _fern(at: Vector2, way: Vector2, long: float, deep: int, alpha: float) -> void:
		var grown := long * minf(1.0, 0.55 + time * 0.05)
		draw_line(at, at + way * grown, _ink(alpha * 0.75, Color("3a5a70")), 0.0045 * deep)
		if deep == 1:
			return
		for i: int in range(1, 7):
			for side: float in [-1.0, 1.0]:
				_fern(at + way * grown * i / 7.0, way.rotated(side * 1.0), long * 0.34 * (1.0 - i * 0.1), deep - 1, alpha)

	func _pond(alpha: float) -> void:
		for i: int in 16:
			var at := Vector2(_dice.randf_range(-0.9, 0.9), _dice.randf_range(-0.9, 0.9)) + Vector2(sin(time * 0.2 + i), cos(time * 0.17 + i * 2.0)) * 0.06
			draw_arc(at, _dice.randf_range(0.015, 0.05), 0, TAU, 20, _ink(alpha * 0.6, Color("3a6a3a")), 0.006)
			draw_circle(at, 0.007, _ink(alpha * 0.7, Color("3a6a3a")))
		var turn := time * 0.7 # The two that dance.
		var place := Vector2(cos(time * 0.23), sin(time * 0.31)) * 0.3
		for side: float in [-1.0, 1.0]:
			var body := place + Vector2.from_angle(turn) * 0.1 * side
			draw_circle(body, 0.085, _ink(alpha * 0.55, Color("7a9a4a") if side > 0.0 else Color("9a5a6a")))
			draw_arc(body, 0.085, 0, TAU, 30, _ink(alpha), 0.007)
			draw_circle(body - Vector2.from_angle(turn) * 0.03 * side, 0.02, _ink(alpha))
			for i: int in 14:
				var out := Vector2.from_angle(TAU * i / 14.0 + 0.2 * sin(time * 6.0 + i))
				draw_line(body + out * 0.085, body + out * 0.115, _ink(alpha * 0.8), 0.005)

	## It fills the view, and it blinks.
	func _unknown(alpha: float) -> void:
		var look := Vector2(sin(time * 0.6), sin(time * 0.43)) * 0.1 * clampf(4.0 - time, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 0.97, _ink(alpha, Color("d8cfae")))
		for i: int in 40:
			var way := Vector2.from_angle(TAU * i / 40.0 + _dice.randf() * 0.1)
			draw_line(way * 0.95, way * _dice.randf_range(0.6, 0.8), _ink(alpha * 0.5, Color("a03a30")), 0.005)
		draw_circle(look, 0.46, _ink(alpha, Color("3a6a5a")))
		for i: int in 60:
			var way := Vector2.from_angle(TAU * i / 60.0)
			draw_line(look + way * 0.2, look + way * _dice.randf_range(0.36, 0.45), _ink(alpha * 0.6, Color("9ac0a0")), 0.007)
		draw_circle(look, 0.2 + 0.02 * sin(time * 1.3), _ink(alpha, Color.BLACK))
		draw_circle(look + Vector2(-0.07, -0.08), 0.045, _ink(alpha, Color(1, 1, 1, 0.8)))
		var shut := clampf(1.0 - absf(fmod(time, 5.0) - 4.6) * 9.0, 0.0, 1.0)
		if shut > 0.0:
			draw_rect(Rect2(-1.1, -1.1, 2.2, 1.1 * shut), _ink(alpha, Color("8a5a48")))
			draw_rect(Rect2(-1.1, 1.1 - 1.1 * shut, 2.2, 1.1 * shut), _ink(alpha, Color("8a5a48")))
