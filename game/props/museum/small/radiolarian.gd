extends Prop
## A radiolarian's skeleton, modeled two thousand times life size and lit from
## inside: a sphere in a sphere, held together by spines.

const MIDDLE := 1.42
const OUTER := 0.27
const TINTS: Array[Color] = [Color("ffd8a0"), Color("7ad8e8"), Color("e890c8"), Color("9ae89a")]

var tint := 0

var _glow: OmniLight3D
var _heart: StandardMaterial3D


func _ready() -> void:
	remember()
	var tool := MuseumInsects.pen(Blocks.paint("#e8ece4 r0.25"))
	var corners := _lattice(tool, OUTER, 3, 0.0058)
	_lattice(tool, OUTER * 0.42, 1, 0.0045)
	for way: Vector3 in corners:
		var middle := Vector3(0, MIDDLE, 0)
		for piece: int in 5: # Spines that taper.
			var t := piece / 5.0
			MuseumInsects.add_line(tool, middle + way * lerpf(OUTER * 0.42, OUTER * 1.75, t), middle + way * lerpf(OUTER * 0.42, OUTER * 1.75, t + 0.2),
					0.009 * (1.0 - t * 0.85), Color.WHITE)
	part(tool.commit(), Vector3.ZERO)
	_heart = StandardMaterial3D.new()
	_heart.emission_enabled = true
	_heart.emission_energy_multiplier = 3.0
	ball(0.045, Vector3(0, MIDDLE, 0), "#ffffff").material_override = _heart
	_glow = lamp(Vector3(0, MIDDLE, 0), Color.WHITE, 1.1, 2.6)
	handle("Change the light", Vector3(0.6, 0.6, 0.6), Vector3(0, MIDDLE, 0), func(_player: Player) -> void:
		tint = (tint + 1) % TINTS.size()
		sound("click", Vector3(0, MIDDLE, 0), -8.0)
		_show())
	_show()


func capture() -> int:
	return tint


func restore(state: int) -> void:
	tint = state
	_show()


func _show() -> void:
	_heart.albedo_color = TINTS[tint]
	_heart.emission = TINTS[tint]
	_glow.light_color = TINTS[tint]


## Draws a ball of hexagons and pentagons. Returns the twelve ways its spines go.
func _lattice(tool: SurfaceTool, radius: float, splits: int, bar: float) -> Array[Vector3]:
	var gold := (1.0 + sqrt(5.0)) / 2.0
	var corners: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-gold, gold]:
			corners.append(Vector3(0, a, b).normalized())
			corners.append(Vector3(a, b, 0).normalized())
			corners.append(Vector3(b, 0, a).normalized())
	var faces: Array[Array] = []
	for i: int in 12:
		for j: int in range(i + 1, 12):
			for k: int in range(j + 1, 12):
				if corners[i].dot(corners[j]) > 0.4 and corners[j].dot(corners[k]) > 0.4 and corners[i].dot(corners[k]) > 0.4:
					faces.append([corners[i], corners[j], corners[k]])
	for split: int in splits - 1:
		var finer: Array[Array] = []
		for face: Array in faces:
			var a: Vector3 = face[0]
			var b: Vector3 = face[1]
			var c: Vector3 = face[2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			finer.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
		faces = finer
	var sides: Dictionary[Vector3i, Vector3] = {}
	var middle := Vector3(0, MIDDLE, 0)
	for face: Array in faces:
		var center: Vector3 = ((face[0] as Vector3) + face[1] + face[2]).normalized()
		for i: int in 3:
			var edge := Vector3i((((face[i] as Vector3) + face[(i + 1) % 3]) * 1000.0).round())
			if sides.has(edge):
				MuseumInsects.add_line(tool, middle + center * radius, middle + sides[edge] * radius, bar, Color.WHITE)
			else:
				sides[edge] = center
	return corners
