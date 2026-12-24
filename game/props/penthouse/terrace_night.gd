extends PenthouseTerraceProp
## One of A.V.'s paintings of the same skyline. Each has fewer lit windows. The
## origin is at the middle of the frame's back and it faces +Z.

const PIXELS := Vector2i(192, 144)
const SIZE := Vector2(0.72, 0.54)

## Share of the windows that are lit, or 0 for a single one.
@export var lit := 1.0
@export var title := "4,112"

static var _dark: Image
static var _windows: Array[Rect2i] = []


func _ready() -> void:
	if _dark == null:
		_paint_skyline()
	var picture := _dark.duplicate() as Image
	var dice := RandomNumberGenerator.new()
	dice.seed = 940
	for i: int in _windows.size():
		var chance := dice.randf()
		var warm := Color(0.95, 0.7, 0.36).lerp(Color(0.8, 0.5, 0.24), dice.randf())
		if chance < lit or (lit == 0.0 and i == _windows.size() / 2):
			picture.fill_rect(_windows[i], warm)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = ImageTexture.create_from_image(picture)
	paint.roughness = 0.4
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.3
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = paint
	part(quad, Vector3(0, 0, 0.022))
	words(title, 0.028, Vector3(0, -0.3, 0.039), Color("2a2010"), "deco")
	var view := station("Look at the painting", "[Esc]  Step back", Vector3(0.86, 0.7, 0.07), Vector3(0, 0, 0.02), Vector3(0, -0.02, 0.66), Vector3(0, -0.02, 0))
	view.event_name = &"item_read"


## Dusk behind a row of towers, laid in with short flat strokes. The windows are
## the same in every picture, so only their light changes.
static func _paint_skyline() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1931
	_dark = Image.create(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
	for y: int in range(0, PIXELS.y, 2):
		var height := 1.0 - float(y) / PIXELS.y
		var sky := Color(0.33, 0.38, 0.47).lerp(Color(0.07, 0.1, 0.18), smoothstep(0.25, 1.0, height))
		var x := 0
		while x < PIXELS.x:
			var long := dice.randi_range(4, 16)
			var tone := sky.lightened(dice.randf() * 0.07).darkened(dice.randf() * 0.09)
			_dark.fill_rect(Rect2i(x, y, long, 3), tone)
			x += long
	for row: int in 3: # From the farthest to the nearest.
		var x := -4
		while x < PIXELS.x:
			var wide := dice.randi_range(11, 22)
			var top := dice.randi_range(34, 84) + row * 17
			var tone := Color(0.16, 0.19, 0.27).lerp(Color(0.03, 0.035, 0.05), row / 2.0)
			_tower(dice, Rect2i(x, top, wide, PIXELS.y - top), tone, row)
			if row == 1 and dice.randf() < 0.35: # Setbacks and a mast.
				_tower(dice, Rect2i(x + 3, top - 9, wide - 6, 9), tone, row)
				_dark.fill_rect(Rect2i(x + wide / 2, top - 22, 1, 13), tone)
			x += wide + dice.randi_range(0, 3)


static func _tower(dice: RandomNumberGenerator, area: Rect2i, tone: Color, row: int) -> void:
	_windows = _windows.filter(func(window: Rect2i) -> bool: return not area.intersects(window))
	for y: int in range(area.position.y, area.end.y, 3):
		_dark.fill_rect(Rect2i(area.position.x, y, area.size.x, 3), tone.lightened(dice.randf() * 0.06))
	_dark.fill_rect(Rect2i(area.position.x, area.position.y, 1, area.size.y), tone.lightened(0.12))
	var step := Vector2i(3 + row, 4 + row)
	for y: int in range(area.position.y + 3, mini(area.end.y, PIXELS.y) - 3, step.y):
		for x: int in range(area.position.x + 2, area.end.x - 2, step.x):
			if x >= 0 and x < PIXELS.x - 2 and dice.randf() < 0.62:
				_windows.append(Rect2i(x, y, 1 + row / 2, 2))
