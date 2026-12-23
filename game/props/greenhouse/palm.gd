extends Prop
## A palm with a ringed trunk and arching fronds, for a planting bed.

const TEXTURE := "greenhouse_palm_bark"

static var _made: Dictionary[String, Array] = {}

## How high the fronds reach, in meters. 3.2, 2.4 and 1.6 share meshes best.
@export var tall := 2.4
## Which of three plants of this size it is. -1 picks one from the prop's name.
@export var kind := -1

## Where the plant starts. A tub raises it.
var lift := 0.0


func _ready() -> void:
	var one := kind if kind >= 0 else absi(String(name).hash()) % 3
	var key := "%.2f %d" % [tall, one]
	if not _made.has(key):
		_made[key] = _grow(tall, one)
	for mesh: Mesh in _made[key]:
		part(mesh, Vector3.UP * lift).rotation.y = one * 2.1
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.035 + tall * 0.022
	trunk.height = tall * 0.55
	var solid := CollisionShape3D.new()
	solid.shape = trunk
	solid.position.y = lift + trunk.height / 2.0
	add_child(solid)


static func _grow(size: float, one: int) -> Array:
	var flora := Flora.new(200 + one)
	var bark := Bark.new(200 + one)
	var top := size * 0.5
	var thick := 0.03 + size * 0.021
	var lean := Vector3(flora.vary(0.0, 0.06), 0, flora.vary(0.0, 0.06)) * size
	var path: Array[Vector3] = []
	var thickness: Array[float] = []
	for i: int in 17:
		var part := i / 16.0
		path.append(lean * part * part + Vector3.UP * (top * part - 0.03))
		# Rings where old fronds fell, a swollen foot and a shaggy neck.
		thickness.append(thick * (lerpf(1.0, 0.72, part) + 0.55 * exp(-part * 9.0) + 0.28 * smoothstep(0.78, 1.0, part) + (0.09 if i % 2 == 0 else -0.03)))
	bark.limb(path, thickness, 10, Color(0.95, 0.88, 0.76, 0.12), 0.05)
	var crown := path[-1]
	# Old leaf bases stand around the neck.
	for i: int in 9:
		flora.leaf(Flora.aim(crown - Vector3.UP * (0.05 + 0.012 * i) * size * 0.4, i * 137.5, 66.0), size * 0.07, thick * 0.9, 25.0, flora.shade(Color("6b5232"), 0.2), Color("8f7a4c"), [1.0, 0.7, 0.0], 24.0, 0.0)
	var fronds := 10
	for i: int in fronds:
		var part := float(i) / (fronds - 1)
		var rise := lerpf(80.0, 22.0, part) + flora.vary(0.0, 5.0)
		var green := Color("4f7f38").lerp(Color("2f5e2c"), part)
		flora.frond(Flora.aim(crown - Vector3.UP * 0.03 * i * size * 0.3, i * 137.5 + flora.vary(0.0, 10.0), rise),
				size * lerpf(0.52, 0.6, part) * flora.vary(1.0, 0.07), lerpf(48.0, 88.0, part), 11, size * 0.17, 0.02 + size * 0.0095, green, 48.0, 34.0, 0.003 + size * 0.0024)
	return [bark.mesh(Bark.material(TEXTURE, Color("8d7a62"), 0.25)), LeafCluster.trimmed(flora.mesh(Flora.material(0.55)))]
