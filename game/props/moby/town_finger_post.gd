class_name MobyTownFingerPost
extends Prop
## Painted boards that point the way, on the corner of the lane. Yaw in degrees, 0 is east.

const ARMS: Array[Array] = [["to_inn", 180.0, 2.88, 0.1], ["to_pots", 7.0, 2.66, 0.16], ["to_chapel", 7.0, 2.84, 0.16], ["to_ship", -90.0, 2.48, 0.1]]
const LONG := 0.78


func _ready() -> void:
	var boards := BowlingAssembly.new()
	var tall := LONG * MobyTownPrint.shape("to_inn")
	for arm: Array in ARMS:
		var hung := pivot(Vector3(0, float(arm[2]), float(arm[3])))
		hung.rotation.y = deg_to_rad(float(arm[1]))
		var where := hung.transform * Transform3D(Basis.IDENTITY, Vector3(LONG / 2.0 + 0.02, 0, 0))
		boards.whole(Shapes.prism(PackedVector2Array([Vector2(-LONG / 2.0, -tall / 2.0), Vector2(LONG / 2.0, -tall / 2.0), Vector2(LONG / 2.0 + 0.09, 0), Vector2(LONG / 2.0, tall / 2.0), Vector2(-LONG / 2.0, tall / 2.0)]),
				0.022, Blocks.material("#22282c r0.8")), where)
		boards.rounded(Vector3(LONG * 0.8, 0.03, 0.045), 0.014, where * Vector3(0.02, tall / 2.0 + 0.008, 0), "moby_snow_loose", Vector3(0, float(arm[1]), 0))
		for side: float in [0.0, PI]:
			var face := part(MobyTownPrint.sheet(String(arm[0]), LONG), Vector3(LONG / 2.0 + 0.02, 0, 0.0125 if side == 0.0 else -0.0125), hung)
			face.rotation.y = side
	part(boards.build(), Vector3.ZERO)
	Blocks.light_from_probes(self)
