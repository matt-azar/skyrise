extends Prop
## A sounding chart of the Well. Whoever drew it ran out of paper, or stopped.

const PAPER := Vector2(0.86, 1.5)
const TOP := 2.28 # The paper's top edge.
const STEP := 0.031 # Paper for each meter.

## Meters, what is there, and 1 where it is written by hand.
const MARKS: Array[Array] = [
	[0, "Surface, level 5", 0], [2, "Windows, level 4", 0], [11, "Level 2", 0], [19.6, "Street", 0],
	[22.6, "Basement 1", 0], [28.6, "Basement 3", 0], [30.4, "Tile ends. Old brick", 0],
	[33.4, "Door", 1], [34.2, "Rock", 0], [38.6, "Walls end", 1], [43, "End of cable", 0],
]


func _ready() -> void:
	var kit := WellKit.new()
	var ink := Color("#22333c")
	var pencil := Color("#5a4a42")
	kit.words("THE WELL", 0.075, _at(0, 0.066), ink, "deco")
	kit.words("Soundings in meters", 0.034, _at(0, 0.134), ink, "serif")
	await FloorManager.breathe(self)
	var start := 0.192
	for i: int in 42:
		var big := i % 5 == 0
		kit.box(Vector3(0.05 if big else 0.024, 0.0022, 0.0004), _at(-0.24, start + i * STEP).origin, ink)
		if big:
			kit.words(str(i), 0.032, _at(-0.325, start + i * STEP), ink, "serif")
		await FloorManager.breathe(self)
	kit.box(Vector3(0.003, 41.4 * STEP, 0.0004), _at(-0.215, start + 20.7 * STEP).origin, ink)
	for mark: Array in MARKS:
		var down := start + float(mark[0]) * STEP
		if down > PAPER.y - 0.06:
			break
		var by_hand := int(mark[2]) == 1
		kit.box(Vector3(0.25 if by_hand else 0.07, 0.0014, 0.0004), _at(-0.07 if by_hand else -0.16, down).origin, pencil if by_hand else ink)
		_left(kit, mark[1], 0.045 if by_hand else 0.033, _at(0.07 if by_hand else -0.115, down), pencil if by_hand else ink, "hand" if by_hand else "serif")
		await FloorManager.breathe(self)
	part(kit.mesh(WellBell._paint()), Vector3.ZERO).visibility_range_end = 9.0
	var paper := part(_paper(), Vector3(0, 0, 0.0305))
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	station("Read the depth chart", "", Vector3(1.0, 1.8, 0.1), Vector3(0, 1.5, 0.06), Vector3(0, 1.5, 1.22), Vector3(0, 1.5, 0))


func _at(x: float, down: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, TOP - down, 0.0325))


func _left(kit: WellKit, text: String, height: float, place: Transform3D, color: Color, font: String) -> void:
	var wide := Lettering.font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * height / 24.0
	var middle := place.translated_local(Vector3(wide / 2.0, 0, 0))
	if font == "hand": # Too loose a line to cut a mesh from.
		words(text, height * 1.33, middle.origin, color, font).shaded = true
	else:
		kit.words(text, height, middle, color, font)


## Old paper with a torn foot.
func _paper() -> Mesh:
	var outline := PackedVector2Array([Vector2(-PAPER.x / 2.0, TOP), Vector2(PAPER.x / 2.0, TOP)])
	var dice := RandomNumberGenerator.new()
	dice.seed = 43
	for i: int in 25:
		var t := i / 24.0
		outline.append(Vector2(PAPER.x * (0.5 - t), TOP - PAPER.y + 0.05 * sin(t * 5.0) + dice.randf_range(-0.014, 0.014)))
	return Shapes.prism(outline, 0.003, Blocks.material("#d9cfae r0.9")).duplicate() as Mesh
