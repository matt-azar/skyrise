class_name MobyChapelPrints
extends Prop
## Wet boots on the floor. They come in at the door and go to the pews, and one pair
## goes by the corner to the pulpit's ladder. After the last of the sermon, once
## nobody looks, there is another set, going out. The origin is the plan's own.

const BOOT := "res://art/pictures/moby_chapel/boot.png"
const STRIDE := 0.62
const APART := 0.085
## Each walk is x, z, x, z... on the plan.
const IN: Array[Array] = [
	[7.7, -8.8, 6.3, -9.6, 5.6, -10.9, 2.4, -11.05], [7.6, -8.6, 6.0, -8.5, 5.5, -10.6, 4.9, -10.95, -1.0, -10.9],
	[7.7, -8.9, 6.6, -7.2, 4.4, -6.5, 0.4, -6.9, -4.6, -6.4, -6.6, -5.9], # Father Mapple, to the corner
	[-6.4, -6.1, -6.0, -8.0, -6.1, -9.2, -7.1, -9.3], # and up
]
const OUT: Array[Array] = [
	[-3.0, -11.1, 4.9, -11.0, 5.7, -10.2, 6.4, -9.0, 7.7, -8.75], [0.8, -10.85, 5.0, -10.8, 6.0, -9.7, 7.7, -8.95],
	[-0.6, -6.6, 4.0, -6.9, 6.2, -7.6, 7.7, -8.6],
]

var gone := false ## The congregation has left.

var _out: MultiMeshInstance3D
var _wait: Timer


func _ready() -> void:
	remember()
	var sole := QuadMesh.new()
	sole.size = Vector2(0.20, 0.31)
	sole.orientation = PlaneMesh.FACE_Y
	var wet := StandardMaterial3D.new()
	wet.albedo_texture = load(BOOT) as Texture2D
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.12
	wet.metallic_specular = 0.7
	sole.material = wet
	_walk(IN, sole)
	_out = _walk(OUT, sole)
	_out.visible = false
	_wait = Timer.new()
	_wait.wait_time = 1.0
	_wait.timeout.connect(_leave)
	add_child(_wait)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var service := MobyChapelService.of(self)
	if service != null:
		service.over.connect(func() -> void:
			if not gone:
				_wait.start())


func _leave() -> void:
	var points: Array[Vector3] = []
	for x: float in [-2.0, 1.0, 4.0, 6.5]:
		points.append(to_global(Vector3(x, 0.05, -10.6 if x < 5.0 else -9.2)))
	var pequod := Pequod.of(self)
	if pequod == null or pequod.is_any_watched(points):
		return
	_wait.stop()
	gone = true
	_out.visible = true
	sound("moby_chapel_boots", Vector3(5.5, 0.3, -10.0), -14.0, 0.95)


func _walk(walks: Array[Array], sole: Mesh) -> MultiMeshInstance3D:
	var places: Array[Transform3D] = []
	for walk: Array in walks:
		var curve := Curve3D.new()
		for i: int in range(0, walk.size(), 2):
			curve.add_point(Vector3(walk[i], 0.004, walk[i + 1]))
		var count := floori(curve.get_baked_length() / STRIDE)
		for i: int in count:
			var at := curve.sample_baked((i + 0.5) * STRIDE)
			var way := (curve.sample_baked((i + 0.7) * STRIDE) - at).normalized()
			var foot := -1.0 if i % 2 == 0 else 1.0
			var turned := atan2(-way.x, -way.z) - foot * 0.13 # Toes, at the picture's top, forward and a little out
			places.append(Transform3D(Basis(Vector3.UP, turned) * Basis.from_scale(Vector3(foot, 1, 1)), at + way.cross(Vector3.UP) * foot * APART + Vector3.UP * 0.0008 * (places.size() % 3)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = sole
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return node


func capture() -> Variant:
	return gone


func restore(state: Variant) -> void:
	gone = bool(state)
	_out.visible = gone
