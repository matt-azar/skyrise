extends Prop
## Cork, pins, and what an office tells itself. Every page can be read.

## Page, where it is pinned, and how crooked.
const PAGES: Array[Array] = [
	["safety", Vector2(-0.473, 0.215), -0.012], ["potluck", Vector2(-0.205, 0.235), 0.02], ["cat", Vector2(0.036, 0.25), -0.02],
	["phones", Vector2(0.262, 0.24), 0.01], ["softball", Vector2(0.492, 0.275), 0.02], ["party", Vector2(-0.465, -0.115), 0.035],
	["carpool", Vector2(-0.21, -0.19), -0.03], ["for_sale", Vector2(-0.01, -0.03), 0.04], ["suggestion", Vector2(0.215, -0.2), -0.03],
	["coffee_fund", Vector2(0.455, -0.03), 0.015],
]
const PINS: Array[String] = ["#c02820 r0.3", "#2060b0 r0.3", "#e0b020 r0.3", "#2f8a4a r0.3", "#f0f0ea r0.3"]


func _ready() -> void:
	var cork := Office80Breaks.printed(self, "cork", Vector2i(1024, 748), func() -> Control: return Office80Drawing.of(_paint_cork), 0.0)
	cork.roughness = 1.0
	part(Office80Breaks.picture(Vector2(1.24, 0.9), Rect2(0, 0, 1, 1), cork), Vector3(0, 0, 0.0145))
	var pins: Array = []
	for i: int in PAGES.size():
		var spot: Vector2 = PAGES[i][1]
		var page := Office80Pinned.add(self, "office80_breaks/" + String(PAGES[i][0]), Vector3(spot.x, spot.y, 0.019), PAGES[i][2])
		var top := spot + Vector2(0, page.size().y / 2.0 - 0.012).rotated(PAGES[i][2])
		pins.append([Shapes.sphere(Vector3(0.012, 0.012, 0.011), Blocks.material(PINS[i % 5]), 10), Office80Breaks.at(top.x, top.y, 0.026)])
	for i: int in 9: # Spares, in the corner, as on every board.
		pins.append([Shapes.sphere(Vector3(0.012, 0.012, 0.011), Blocks.material(PINS[i % 5]), 10), Office80Breaks.at(0.42 + i % 5 * 0.028, -0.34 - i / 5 * 0.03 + 0.007 * sin(i * 5.0), 0.02)])
	part(Office80Breaks.join(pins), Vector3.ZERO).visibility_range_end = 10.0


func _paint_cork(on: Office80Drawing) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 26
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("b88a54"))
	var tints: Array[Color] = [Color("a87840"), Color("c89c66"), Color("946634"), Color("d4ac78"), Color("7a5228")]
	for i: int in 9000:
		on.draw_circle(Vector2(dice.randf() * on.size.x, dice.randf() * on.size.y), dice.randf_range(0.8, 3.2), Color(tints[i % 5], 0.55))
	for i: int in 40: # Old pin holes.
		on.draw_circle(Vector2(dice.randf() * on.size.x, dice.randf() * on.size.y), 1.6, Color("3a2410"))
	for ghost: Rect2 in [Rect2(604, 520, 130, 170), Rect2(60, 60, 170, 230)]: # Where a page hung for years.
		on.draw_rect(ghost, Color(1.0, 0.9, 0.7, 0.1))
