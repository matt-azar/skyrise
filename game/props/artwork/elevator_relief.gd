extends Prop
## A brass relief in the elevator: the tower with the sun, or the moon, behind it.
## Faces +Z. One mesh.

const SIZE := Vector2(0.68, 1.24)
const GOLD := "#d9ad60 r0.3 m0.55"
const DARK := "#8a6630 r0.42 m0.6"


func _ready() -> void:
	var made := ArtMesh.new()
	made.block(Vector3(0, 0, 0.004), Vector3(SIZE.x, SIZE.y, 0.008), "#241a14 r0.36 m0.2")
	made.frame("brass", SIZE)
	made.border(SIZE / 2.0 - Vector2.ONE * 0.022, SIZE / 2.0 - Vector2.ONE * 0.019, 0.0084, 0.0084, GOLD)
	# Rays from behind the tower, long and short in turn, cut off by the border.
	var middle := Vector2(0, 0.16)
	var edge := SIZE / 2.0 - Vector2.ONE * 0.03
	for i: int in 33:
		var angle := lerpf(-0.12, PI + 0.12, i / 32.0)
		var way := Vector2(cos(angle), sin(angle))
		var reach := minf((edge.x - middle.x * signf(way.x)) / maxf(absf(way.x), 0.001), (edge.y - middle.y) / maxf(way.y, 0.001))
		var long := reach if i % 2 == 0 else reach * 0.72
		var from := middle + way * 0.15
		var to := middle + way * long
		made.block(Vector3((from.x + to.x) / 2.0, (from.y + to.y) / 2.0, 0.0095), Vector3(from.distance_to(to), 0.006 if i % 2 == 0 else 0.0035, 0.004),
				GOLD if i % 2 == 0 else DARK, Basis(Vector3.BACK, angle))
	var disc := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.135, 0), Vector2(0.135, 0.004), Vector2(0.128, 0.006), Vector2(0, 0.007)]),
			Blocks.material("#e9cd92 r0.26 m0.5"), 48), Vector3(middle.x, middle.y, 0.008))
	disc.rotation.x = PI / 2.0
	# Neighbors, then the tower in front.
	# The two tall ones overlap those beside them, so they stand 3 mm further back.
	for low: Array in [[-0.262, 0.1, 0.3], [-0.165, 0.09, 0.44], [0.17, 0.1, 0.4], [0.27, 0.085, 0.26], [-0.215, 0.06, 0.52], [0.222, 0.05, 0.5]]:
		var is_back: bool = low[1] < 0.07
		made.block(Vector3(low[0], -SIZE.y / 2.0 + 0.03 + low[2] / 2.0, 0.0115 if is_back else 0.013), Vector3(low[1] - 0.006, low[2], 0.007 if is_back else 0.01), "#a37b3c r0.36 m0.6" if is_back else DARK)
	var foot := -SIZE.y / 2.0 + 0.03
	var up := foot
	# One straight shaft, then the crown.
	for step: Array in [[0.13, 0.94, 0.03], [0.09, 0.025, 0.026], [0.05, 0.025, 0.022]]:
		made.block(Vector3(0, up + float(step[1]) / 2.0, 0.008 + float(step[2]) / 2.0), Vector3(step[0], step[1], step[2]), GOLD)
		var ribs := roundi(float(step[0]) / 0.03)
		for rib: int in ribs: # Dark lines of windows between piers.
			made.block(Vector3((rib + 0.5 - ribs / 2.0) * float(step[0]) / ribs, up + float(step[1]) / 2.0 - 0.006, 0.0082 + float(step[2])),
					Vector3(0.011, float(step[1]) - 0.03, 0.001), "#4a3518 r0.5 m0.5")
		up += float(step[1])
	made.block(Vector3(0, up + 0.05, 0.018), Vector3(0.011, 0.1, 0.01), GOLD)
	part(made.finish(ArtMesh.material("pins", 0.7)), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
