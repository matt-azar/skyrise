extends Prop
## "An old wooden settle, carved all over like a bench on the Battery." A sailor
## left his ship half carved on it, and it can be got on with.

const DOTS := Vector2i(160, 160)
const WIDE := 0.30
const AT := Vector3(0.62, 0.98, -0.195)
const LENGTH := 9.0 # Seconds of carving.

## The ship, in strokes. Each is a list of points from the top left corner. Plain arrays:
## Godot 4.7 sometimes fills a constant list of packed ones with garbage.
const STROKES: Array[Array] = [
	[Vector2(0.14, 0.72), Vector2(0.20, 0.82), Vector2(0.78, 0.82), Vector2(0.88, 0.68)],
	[Vector2(0.14, 0.72), Vector2(0.50, 0.75), Vector2(0.88, 0.68)],
	[Vector2(0.88, 0.68), Vector2(0.98, 0.60)],
	[Vector2(0.32, 0.72), Vector2(0.32, 0.18)], [Vector2(0.52, 0.74), Vector2(0.52, 0.10)], [Vector2(0.72, 0.71), Vector2(0.72, 0.20)],
	[Vector2(0.42, 0.62), Vector2(0.44, 0.46), Vector2(0.60, 0.46), Vector2(0.63, 0.62), Vector2(0.42, 0.62)],
	[Vector2(0.44, 0.43), Vector2(0.45, 0.30), Vector2(0.59, 0.30), Vector2(0.60, 0.43), Vector2(0.44, 0.43)],
	[Vector2(0.24, 0.62), Vector2(0.25, 0.48), Vector2(0.38, 0.48), Vector2(0.40, 0.62), Vector2(0.24, 0.62)],
	[Vector2(0.65, 0.62), Vector2(0.66, 0.48), Vector2(0.77, 0.48), Vector2(0.79, 0.62), Vector2(0.65, 0.62)],
	[Vector2(0.25, 0.45), Vector2(0.26, 0.32), Vector2(0.37, 0.32), Vector2(0.38, 0.45), Vector2(0.25, 0.45)],
	[Vector2(0.67, 0.45), Vector2(0.67, 0.33), Vector2(0.76, 0.33), Vector2(0.77, 0.45), Vector2(0.67, 0.45)],
	[Vector2(0.98, 0.60), Vector2(0.72, 0.26)], [Vector2(0.52, 0.10), Vector2(0.60, 0.13), Vector2(0.52, 0.16)],
	[Vector2(0.06, 0.88), Vector2(0.18, 0.86), Vector2(0.30, 0.89), Vector2(0.44, 0.86), Vector2(0.58, 0.89), Vector2(0.72, 0.86), Vector2(0.86, 0.89), Vector2(0.96, 0.87)],
	[Vector2(0.10, 0.94), Vector2(0.24, 0.92), Vector2(0.40, 0.95), Vector2(0.56, 0.92), Vector2(0.70, 0.95), Vector2(0.86, 0.92)],
]

var progress := 0.16 ## The sailor had done this much.

var _path: PackedVector2Array = []
var _drawn := 0
var _cuts: Image
var _texture: ImageTexture
var _station: PropStation
var _knife: Node3D
var _scratch := 0.0


func _ready() -> void:
	remember()
	MobyInnParts.panel(self, Vector2(1.72, 0.86), Vector3(0, 1.03, -0.207), MobyInnParts.picture("carving", 0.72))
	for stroke: Array in STROKES:
		for i: int in stroke.size() - 1:
			var from := stroke[i] as Vector2
			var to := stroke[i + 1] as Vector2
			var steps := ceili(from.distance_to(to) * 110.0)
			for k: int in steps:
				_path.append(from.lerp(to, float(k) / steps))
	var plank := pivot(AT)
	box(Vector3(WIDE + 0.03, WIDE + 0.03, 0.014), Vector3(0, 0, -0.002), "moby_board_loose", plank)
	_cuts = Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_RGBA8)
	_cuts.fill(Color(0.72, 0.56, 0.36, 0.0))
	_texture = ImageTexture.create_from_image(_cuts)
	var look := StandardMaterial3D.new()
	look.albedo_texture = _texture
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 0.9
	MobyInnParts.panel(self, Vector2(WIDE, WIDE), Vector3(0, 0, 0.0062), look, plank)
	_knife = pivot(Vector3.ZERO, plank)
	part(HotelParts.shared("moby_inn_knife", func() -> Array: return [HotelParts.tube([Vector3.ZERO, Vector3(0.012, -0.008, 0.075)] as Array[Vector3], 0.0032, "#9a9c9c r0.3 m0.9"), HotelParts.tube([Vector3(0.012, -0.008, 0.075), Vector3(0.028, -0.02, 0.17)] as Array[Vector3], 0.010, "#3a261a r0.6")]), Vector3.ZERO, _knife)
	_knife.hide()
	_station = station("Get on with the carving", "Hold [Space]  Carve", Vector3(WIDE + 0.06, WIDE + 0.06, 0.08), AT + Vector3(0, 0, 0.03), AT + Vector3(0, 0.05, 0.62), AT)
	_station.field_of_view = 42.0
	_station.began.connect(func() -> void:
		set_process(true)
		_knife.visible = progress < 1.0
		if progress < 0.2:
			Captions.say(self, "“He was trying his hand at a ship under full sail, but he didn’t make much headway.” He left his jack-knife."))
	_station.finished.connect(func() -> void:
		_knife.hide()
		set_process(false))
	set_process(false)
	_cut()


func capture() -> Variant:
	return progress


func restore(state: Variant) -> void:
	progress = float(state)
	_cut()
	if progress >= 1.0:
		_station.prompt = "Look at the ship"


func _process(delta: float) -> void:
	if progress >= 1.0 or not _station.is_held():
		return
	progress = minf(progress + delta / LENGTH, 1.0)
	_cut()
	var tip := _path[mini(_drawn, _path.size() - 1)]
	_knife.position = Vector3((tip.x - 0.5) * WIDE, (0.5 - tip.y) * WIDE, 0.008)
	_scratch -= delta
	if _scratch <= 0.0:
		_scratch = randf_range(0.32, 0.5)
		sound("moby_inn_carve", AT, -9.0, randf_range(0.9, 1.15))
	if progress >= 1.0:
		_knife.hide()
		_station.prompt = "Look at the ship"
		Captions.say(self, "A ship under full sail. Under it somebody has cut, small: SHE FLOATS.")


func _cut() -> void:
	var to := roundi(progress * _path.size())
	if to == _drawn:
		return
	for i: int in range(_drawn, to):
		var at := Vector2i(_path[i] * Vector2(DOTS))
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var dot := (at + Vector2i(x, y)).clamp(Vector2i.ZERO, DOTS - Vector2i.ONE)
				var shade := Color(0.80, 0.64, 0.42) if x + y > 0 else Color(0.16, 0.10, 0.06)
				_cuts.set_pixelv(dot, Color(shade, 0.95))
	_drawn = to
	_texture.update(_cuts)
