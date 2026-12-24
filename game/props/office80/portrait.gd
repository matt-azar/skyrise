extends Prop
## The founder, in oils. A light burns in the painted tower behind him, and it is
## never in the same window when you come back.

const CANVAS := Vector2(0.8, 1.0)
const CUTS: Array[Vector2] = [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.026), Vector2(0.088, 0.044), Vector2(0.07, 0.05), Vector2(0.056, 0.036), Vector2(0.04, 0.04), Vector2(0.028, 0.03), Vector2(0.016, 0.034), Vector2(0.008, 0.024), Vector2(0, 0.022)]
## Windows of the tower, in parts of the picture's width and height from its middle.
const WINDOWS: Array[Vector2] = [Vector2(0.318, 0.215), Vector2(0.345, 0.115), Vector2(0.304, 0.055), Vector2(0.331, 0.24), Vector2(0.357, 0.02), Vector2(0.318, 0.135), Vector2(0.345, 0.19), Vector2(0.331, -0.03)]

var visit := 0

var _light: MeshInstance3D


func _ready() -> void:
	remember()
	for side: int in 4:
		var out := Vector3.UP.rotated(Vector3.BACK, side * PI / 2.0)
		var long := CANVAS.x + 0.2 if side % 2 == 0 else CANVAS.y
		var bar := part(Shapes.prism(PackedVector2Array(CUTS), long, Blocks.material("#a8843c r0.4 m0.85")), out * (CANVAS.y if side % 2 == 0 else CANVAS.x) / 2.0)
		bar.basis = Basis(out, Vector3.BACK, out.cross(Vector3.BACK))
		await FloorManager.breathe(self)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]: # Leaves carved at the corners.
			var corner := Vector3(x * (CANVAS.x / 2.0 + 0.052), y * (CANVAS.y / 2.0 + 0.052), 0.046)
			for i: int in 5:
				var leaf := part(Shapes.sphere(Vector3(0.026, 0.07, 0.016), Blocks.material("#b8924a r0.35 m0.85"), 12), corner + Vector3(0, 0.022, 0).rotated(Vector3.BACK, TAU * i / 5.0))
				leaf.rotation.z = TAU * i / 5.0
		await FloorManager.breathe(self)
	box(Vector3(0.26, 0.034, 0.003), Vector3(0, -CANVAS.y / 2.0 - 0.052, 0.052), Office80Brandt.PLAQUE)
	Office80Brandt.fuse(self)
	await FloorManager.breathe(self)
	var picture := QuadMesh.new()
	picture.size = CANVAS
	var paint := Office80Brandt.canvas("founder")
	paint.normal_scale = 0.45
	picture.material = paint
	part(picture, Vector3(0, 0, 0.022))
	await FloorManager.breathe(self)
	words("CORNELIUS VESPER, FOUNDER", 0.0125, Vector3(0, -CANVAS.y / 2.0 - 0.0465, 0.0542), Office80Brandt.ENGRAVED, "serif_bold")
	words("1851 - 1911", 0.0105, Vector3(0, -CANVAS.y / 2.0 - 0.0605, 0.0542), Office80Brandt.ENGRAVED, "serif_bold")
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_texture = _dab()
	var spot := QuadMesh.new()
	spot.size = Vector2(0.03, 0.034)
	spot.material = glow
	_light = part(spot, Vector3.ZERO)
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place_light()
	var close := station("Look closely", "", Vector3(1.0, 1.2, 0.06), Vector3(0, 0, 0.03), Vector3(0.04, 0.06, 1.0), Vector3(0.04, 0.05, 0))
	close.field_of_view = 50.0


func capture() -> Variant:
	return visit


func restore(state: Variant) -> void:
	visit = int(state) + 1
	_place_light()


func _place_light() -> void:
	var at := WINDOWS[posmod(visit * 5, WINDOWS.size())]
	_light.position = Vector3(at.x * CANVAS.x, at.y * CANVAS.y, 0.0228)


## A few strokes of yellow with a warm haze.
func _dab() -> ImageTexture:
	var image := Image.create(32, 36, false, Image.FORMAT_RGBA8)
	for y: int in 36:
		for x: int in 32:
			var p := Vector2(x - 15.5, y - 17.5)
			var pane := clampf(4.2 - absf(p.x + sin(y * 1.3) * 0.5), 0.0, 1.0) * clampf(6.0 - absf(p.y + sin(x * 1.9) * 0.6), 0.0, 1.0)
			var haze := exp(-p.length_squared() / 55.0) * 0.32
			var tint := Color(0.96, 0.72, 0.32).lerp(Color(1.0, 0.86, 0.52), 0.5 + 0.5 * sin(y * 1.7 + x * 0.4))
			tint.a = maxf(pane * 0.92, haze)
			image.set_pixel(x, y, tint)
	return ImageTexture.create_from_image(image)
