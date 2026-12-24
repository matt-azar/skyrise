class_name HospitalWardDream
extends Control
## A dream without words: the eyes close, and the lamps of a long corridor go by
## overhead, as if the bed were being wheeled somewhere kind. Then the ceiling is
## gone, there are stars, and far below a tall building with one window lit.

const CLOSING := 1.8

var at := 0.0 ## Seconds since the eyes closed.
var length := 27.0

var _soft: GradientTexture2D
var _stars: PackedVector3Array = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_soft = GradientTexture2D.new()
	_soft.width = 128
	_soft.height = 128
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	_soft.gradient = Gradient.new()
	_soft.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	_soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	var dice := RandomNumberGenerator.new()
	dice.seed = 39
	for i: int in 150:
		_stars.append(Vector3(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.8, 0.9), dice.randf()))


func _draw() -> void:
	var shut := smoothstep(0.0, CLOSING, at)
	if at < CLOSING: # Lids, from above and below.
		var half := size.y / 2.0 * shut
		draw_rect(Rect2(0, 0, size.x, half), Color.BLACK)
		draw_rect(Rect2(0, size.y - half, size.x, half), Color.BLACK)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, shut * 0.8))
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("05060c"))
	var middle := size / 2.0
	var corridor := smoothstep(2.4, 4.5, at) * (1.0 - smoothstep(length * 0.5, length * 0.6, at))
	if corridor > 0.0:
		for i: int in 6: # Each lamp comes from ahead, grows and passes over the brow.
			var way := fposmod(at * 0.21 + i / 6.0, 1.0)
			var near := 1.0 / lerpf(5.0, 0.42, way)
			var spot := middle + Vector2(sin(at * 0.35) * 14.0, size.y * (0.18 - near * 0.42))
			var glow := size.y * 0.42 * near
			var light := corridor * smoothstep(0.0, 0.2, way) * (1.0 - smoothstep(0.86, 1.0, way))
			_light(spot, glow * 2.4, Color(1.0, 0.74, 0.4, 0.2 * light))
			_light(spot, glow * 0.7, Color(1.0, 0.9, 0.7, 0.8 * light))
	var sky := smoothstep(length * 0.53, length * 0.72, at)
	if sky <= 0.0:
		return
	for star: Vector3 in _stars:
		var drift := Vector2(star.x, star.y - (at - length * 0.5) * 0.012 * (0.4 + star.z))
		_light(middle + drift * size.y, 3.0 + star.z * 9.0, Color(0.82, 0.88, 1.0, sky * (0.35 + 0.6 * star.z) * (0.8 + 0.2 * sin(at * 1.3 + star.z * 40.0))))
	# The tower. One window, and somebody counting.
	var rise := smoothstep(length * 0.62, length * 0.95, at)
	var wide := size.y * 0.13
	var top := size.y * lerpf(1.02, 0.52, rise)
	draw_rect(Rect2(middle.x - wide / 2.0, top, wide, size.y), Color(0.02, 0.025, 0.05, sky))
	draw_rect(Rect2(middle.x - wide * 0.3, top - size.y * 0.04, wide * 0.6, size.y * 0.05), Color(0.02, 0.025, 0.05, sky))
	_light(Vector2(middle.x + wide * 0.18, top + size.y * 0.16), size.y * 0.05, Color(1.0, 0.8, 0.45, 0.7 * sky * rise))
	draw_rect(Rect2(middle.x + wide * 0.18 - 3.0, top + size.y * 0.16 - 4.0, 6.0, 8.0), Color(1.0, 0.88, 0.6, sky * rise))


func _light(spot: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(_soft, Rect2(spot - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)
