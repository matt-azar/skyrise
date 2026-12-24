extends RefCounted
## Photographs of the city at night, drawn by arithmetic. The same `number`
## always gives the same buildings, and a window lit in a darker picture is lit
## in every brighter one. A `coarse` under 1 makes the buildings and windows smaller.


static func picture(size: Vector2i, number: int, lit: float, coarse := 1.0) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	var unit := size.y / 320.0 * coarse
	for band: int in 24: # A sky a little paler toward the ground.
		var y := floori(band * size.y / 24.0)
		image.fill_rect(Rect2i(0, y, size.x, ceili(size.y / 24.0) + 1), _tone(0.07 + 0.012 * band))
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	for layer: int in 3:
		var x := -20.0 * unit
		while x < size.x:
			var wide := dice.randf_range(26.0, 58.0) * unit
			var high := dice.randf_range(0.3, 0.86) * size.y * (1.0 - layer * 0.2)
			_tower(image, dice, Vector2(x, size.y - high), Vector2(wide, high), unit, layer, lit)
			x += wide + dice.randf_range(-6.0, 10.0) * unit
	return image


static func _tower(image: Image, dice: RandomNumberGenerator, at: Vector2, size: Vector2, unit: float, layer: int, lit: float) -> void:
	var wall := _tone([0.13, 0.095, 0.06][layer])
	image.fill_rect(Rect2i(Vector2i(at), Vector2i(size)), wall)
	if dice.randf() < 0.5: # A setback on top.
		image.fill_rect(Rect2i(Vector2i(at + Vector2(size.x * 0.2, -14.0 * unit)), Vector2i(int(size.x * 0.6), int(15.0 * unit))), wall)
	if dice.randf() < 0.25:
		image.fill_rect(Rect2i(Vector2i(at + Vector2(size.x * 0.48, -34.0 * unit)), Vector2i(maxi(int(1.6 * unit), 1), int(35.0 * unit))), wall)
	var step := Vector2(5.2, 7.4) * unit * (1.0 + layer * 0.35)
	var pane := Vector2i(maxi(int(step.x * 0.46), 1), maxi(int(step.y * 0.5), 1))
	for row: int in floori((size.y - 4.0 * unit) / step.y):
		for column: int in floori((size.x - 3.0 * unit) / step.x):
			var chance := dice.randf()
			var glow := dice.randf_range(0.55, 1.0)
			if chance < lit:
				image.fill_rect(Rect2i(Vector2i(at + Vector2(3.0 * unit + column * step.x, 5.0 * unit + row * step.y)), pane), _tone(glow))


## Old prints are brown.
static func _tone(light: float) -> Color:
	return Color(light, light * 0.93, light * 0.8)
