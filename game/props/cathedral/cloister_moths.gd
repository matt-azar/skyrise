extends Prop
## Moths round a lantern, whose flame is at the origin, less a little.

const COUNT := 5

var _moths: MultiMeshInstance3D
var _time := 0.0


func _ready() -> void:
	var places: Array[Transform3D] = []
	for i: int in COUNT:
		places.append(Transform3D.IDENTITY)
	_moths = CathedralCloister.grow_many(self, "moth", places)
	_moths.custom_aabb = AABB(Vector3(-0.7, -0.5, -0.7), Vector3(1.4, 1.1, 1.4))
	lamp(Vector3(0, -0.12, 0), Color("ffb56b"), 0.8, 5.0)


func _process(delta: float) -> void:
	_moths.visible = CathedralCloister.near(self, 9.0)
	if not _moths.visible:
		return
	_time += delta
	for i: int in COUNT:
		var t := _time * (1.1 + i * 0.23) + i * 1.9
		var r := 0.2 + 0.13 * sin(t * 0.71 + i) + 0.05 * sin(t * 3.3)
		var at := Vector3(cos(t * 1.6) * r, -0.12 + 0.17 * sin(t * 1.13 + i), sin(t * 1.6) * r)
		var beat := absf(sin(_time * 34.0 + i * 1.3))
		_moths.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -t * 1.6).scaled(Vector3(0.35 + 0.65 * beat, 1, 1)), at))
