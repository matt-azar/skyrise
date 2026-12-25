class_name LullBarStock
## The bar's bottles: their shapes, and the glass and label they are drawn with.

const LABELS := "res://art/textures/jazz_bar/labels.webp"
const PAINT := preload("res://game/props/bowling/bar_bottle.gdshader")

## Outline, label from and to, half the label's width, where the cap starts.
const SHAPES: Dictionary[String, Array] = {
	"round": [[[0, 0], [0.036, 0], [0.039, 0.004], [0.039, 0.165], [0.034, 0.19], [0.016, 0.215], [0.0135, 0.225], [0.0135, 0.262], [0.0155, 0.264], [0.0155, 0.288], [0, 0.288]], 0.04, 0.13, 0.035, 0.258],
	"tall": [[[0, 0], [0.033, 0], [0.036, 0.004], [0.036, 0.195], [0.028, 0.222], [0.0145, 0.245], [0.0135, 0.29], [0.0155, 0.292], [0.0155, 0.318], [0, 0.318]], 0.055, 0.145, 0.035, 0.287],
	"slim": [[[0, 0], [0.028, 0], [0.031, 0.004], [0.031, 0.15], [0.025, 0.2], [0.0135, 0.25], [0.0125, 0.3], [0.0145, 0.302], [0.0145, 0.325], [0, 0.325]], 0.045, 0.13, 0.031, 0.296],
	"squat": [[[0, 0], [0.044, 0], [0.048, 0.005], [0.05, 0.06], [0.047, 0.115], [0.036, 0.14], [0.016, 0.16], [0.0145, 0.2], [0.017, 0.202], [0.0175, 0.228], [0, 0.23]], 0.02, 0.105, 0.036, 0.197],
	"square": [[[0, 0], [0.036, 0], [0.041, 0.004], [0.041, 0.175], [0.037, 0.187], [0.017, 0.197], [0.0145, 0.203], [0.0145, 0.228], [0.0175, 0.23], [0.0175, 0.256], [0, 0.256]], 0.045, 0.145, 0.038, 0.224],
	"champagne": [[[0, 0], [0.038, 0], [0.0425, 0.005], [0.0425, 0.13], [0.038, 0.165], [0.025, 0.21], [0.0155, 0.245], [0.0145, 0.27], [0.018, 0.274], [0.018, 0.284], [0.0165, 0.288], [0.019, 0.302], [0.014, 0.314], [0, 0.316]], 0.035, 0.13, 0.038, 0.215],
	"decanter": [[[0, 0], [0.042, 0], [0.047, 0.005], [0.05, 0.05], [0.046, 0.1], [0.032, 0.14], [0.0155, 0.17], [0.0135, 0.205], [0.018, 0.212], [0.01, 0.217], [0.01, 0.222], [0.02, 0.236], [0.02, 0.246], [0.008, 0.262], [0, 0.263]], 0.018, 0.095, 0.034, 0.209],
	"monk": [[[0, 0], [0.043, 0], [0.047, 0.004], [0.044, 0.05], [0.036, 0.12], [0.026, 0.185], [0.018, 0.215], [0.0145, 0.235], [0.0145, 0.262], [0.0175, 0.264], [0.0175, 0.288], [0, 0.288]], 0.032, 0.115, 0.034, 0.258],
	"flask": [[[0, 0], [0.034, 0], [0.038, 0.004], [0.04, 0.09], [0.043, 0.13], [0.036, 0.16], [0.018, 0.176], [0.0135, 0.19], [0.0135, 0.222], [0.0165, 0.224], [0.0165, 0.25], [0, 0.25]], 0.022, 0.115, 0.036, 0.219],
	"dasher": [[[0, 0], [0.022, 0], [0.0245, 0.003], [0.0245, 0.1], [0.02, 0.116], [0.0085, 0.13], [0.008, 0.155], [0.0105, 0.156], [0.0105, 0.166], [0.004, 0.174], [0.004, 0.186], [0, 0.187]], 0.016, 0.092, 0.03, 0.15],
	"carafe": [[[0, 0], [0.04, 0], [0.044, 0.004], [0.044, 0.09], [0.036, 0.125], [0.02, 0.15], [0.019, 0.175], [0.026, 0.195], [0.024, 0.195], [0, 0.18]], 0.022, 0.085, 0.034, 0.5],
	"jar": [[[0, 0], [0.036, 0], [0.039, 0.004], [0.039, 0.115], [0.034, 0.13], [0.028, 0.136], [0.028, 0.145], [0.03, 0.146], [0.03, 0.162], [0.008, 0.166], [0.006, 0.18], [0, 0.182]], 0.025, 0.105, 0.036, 0.144],
	"pump": [[[0, 0], [0.036, 0], [0.041, 0.004], [0.041, 0.13], [0.036, 0.15], [0.026, 0.162], [0.029, 0.166], [0.029, 0.18], [0.011, 0.186], [0.007, 0.2], [0.007, 0.24], [0.013, 0.244], [0.013, 0.254], [0, 0.258]], 0.028, 0.135, 0.039, 0.164],
	"milk": [[[0, 0], [0.036, 0], [0.04, 0.004], [0.04, 0.13], [0.036, 0.15], [0.021, 0.185], [0.0205, 0.215], [0.024, 0.217], [0.024, 0.228], [0, 0.23]], 0.03, 0.12, 0.034, 0.216],
	"siphon": [[[0, 0], [0.042, 0], [0.047, 0.005], [0.049, 0.05], [0.047, 0.15], [0.038, 0.19], [0.02, 0.212], [0.018, 0.222], [0.02, 0.224], [0.021, 0.25], [0.016, 0.268], [0, 0.27]], -2.0, -1.0, 0.01, 0.222],
}
## What fills the shelves: shape, glass, label, cap.
const BACK: Array[Array] = [
	["square", "#6fa890", 0], ["round", "#a4541a", 1], ["decanter", "#9a4a16", 2], ["tall", "#4c1410", 3], ["squat", "#c8742a", 4], ["flask", "#a8bcae", 5], ["monk", "#7f9a2c", 6], ["slim", "#5a3a96", 7],
	["champagne", "#2c4430", 8], ["slim", "#8fae4a", 11], ["round", "#b87a2c", 23], ["square", "#8a3f14", 24], ["squat", "#b8701e", 25], ["tall", "#86a07a", 26], ["flask", "#d2d8d0", 27], ["slim", "#b4ccd8", 28],
	["monk", "#6a1430", 29], ["round", "#c08a34", 30], ["decanter", "#341a10", 31], ["square", "#c8d2c4", 32], ["tall", "#8a5418", 33], ["squat", "#4a0f1c", 34], ["champagne", "#22382a", 8],
]

static var _meshes: Dictionary[String, Mesh] = {}


static func outline(shape: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in SHAPES[shape][0]:
		points.append(Vector2(point[0], point[1]))
	return points


static func tall(shape: String) -> float:
	var top := 0.0
	for point: Vector2 in outline(shape):
		top = maxf(top, point.y)
	return top


static func mesh(shape: String) -> Mesh:
	if not _meshes.has(shape):
		_meshes[shape] = Shapes.lathe(outline(shape), null, 18)
	return _meshes[shape]


static func paint(shape: String, many := false) -> ShaderMaterial:
	var spec: Array = SHAPES[shape]
	var made := ShaderMaterial.new()
	made.shader = PAINT
	made.set_shader_parameter(&"many", many)
	made.set_shader_parameter(&"across", 6.0)
	made.set_shader_parameter(&"labels", load(LABELS))
	var radius := outline(shape)[2].x
	made.set_shader_parameter(&"label_at", Vector4(spec[1], spec[2], float(spec[3]) / radius, radius))
	made.set_shader_parameter(&"neck", Vector2(spec[4], tall(shape)))
	made.set_shader_parameter(&"cap", {"champagne": Color("d8b45c"), "decanter": Color("dfe6e4"), "pump": Color("d8d8d4"), "monk": Color("7a1c1c"), "milk": Color("e8e8e0"), "dasher": Color("e6dcc4")}.get(shape, Color("b8764c")))
	return made


static func bottle(shape: String, tint: Color, label: int, full := 0.8, light := 0.25) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(shape)
	var look := paint(shape)
	look.set_shader_parameter(&"glass", tint)
	look.set_shader_parameter(&"look", Vector4(label, full, light, 0))
	node.material_override = look
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node
