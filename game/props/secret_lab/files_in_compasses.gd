extends LabFilesInside
## Twenty compasses in a tray. They agree with one another, and not with north.

const ACROSS := 5
const DOWN := 4

var _needles: MultiMesh
var _turns: PackedFloat32Array = []
var _shaken := 0.0
var _places: Array[Vector3] = []


func fill() -> void:
	var tilt := 38.0 # The tray leans toward whoever opens it.
	var tray := crate.pivot(Vector3(0, 0.12, -0.02), self)
	tray.rotation.x = deg_to_rad(tilt)
	tray.name = "Tray"
	straw(16, 0.03)
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.7, 0.02, 0.5), 0.005, Vector3.ZERO, "#4c4136 r0.9")
	art.rounded(Vector3(0.68, 0.03, 0.06), 0.005, Vector3(0, -0.11, 0.2), "#7a5c36 r0.8", Vector3(-tilt, 0, 0))
	for i: int in ACROSS * DOWN:
		var at := Vector3((i % ACROSS - 2) * 0.135, 0.012, (i / ACROSS - 1.5) * 0.12)
		_places.append(at)
		art.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.052, 0.014), Vector2(0.046, 0.018), Vector2(0.044, 0.012), Vector2(0.0, 0.012)], at, "#b08d4a r0.35 m0.85", Vector3.ZERO, 20)
		art.cylinder(0.043, 0.001, at + Vector3(0, 0.0128, 0), "#ece6d4 r0.8", Vector3.ZERO, 18)
		for k: int in 4:
			art.box(Vector3(0.002, 0.001, 0.009), at + Vector3(sin(k * PI / 2) * 0.036, 0.0138, cos(k * PI / 2) * 0.036), "#26241f r0.8", Vector3(0, k * 90.0, 0))
	crate.part(art.build(), Vector3.ZERO, tray)
	var needle := BowlingAssembly.new()
	needle.prism(PackedVector2Array([Vector2(-0.004, 0), Vector2(0.004, 0), Vector2(0, 0.034)]), 0.0015, Vector3.ZERO, "#a02c22 r0.4", Vector3(-90, 0, 0))
	needle.prism(PackedVector2Array([Vector2(-0.004, 0), Vector2(0, -0.03), Vector2(0.004, 0)]), 0.0015, Vector3.ZERO, "#e8e4d8 r0.4", Vector3(-90, 0, 0))
	needle.cylinder(0.003, 0.004, Vector3.ZERO, "#b08d4a r0.35 m0.85", Vector3.ZERO, 8)
	_needles = MultiMesh.new()
	_needles.transform_format = MultiMesh.TRANSFORM_3D
	_needles.mesh = needle.build()
	_needles.instance_count = _places.size()
	_turns.resize(_places.size())
	for i: int in _places.size():
		_turns[i] = i * 0.9
	var node := MultiMeshInstance3D.new()
	node.multimesh = _needles
	tray.add_child(node)
	_point(1.0)
	use("Tap the glass", Vector3(0.7, 0.12, 0.5), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		hear("lab_files_compasses", -8.0)
		_shaken = 1.6
		tell("They scatter, look about, and find you again."), tray).name = "Glass"


func opened() -> void:
	hear("lab_files_compasses", -14.0)
	await get_tree().create_timer(1.2, false).timeout
	if is_inside_tree() and is_seen():
		tell("Every needle is pointing at you.")


func _process(delta: float) -> void:
	if is_seen(4.5):
		_shaken = maxf(_shaken - delta, 0.0)
		_point(delta)


func _point(delta: float) -> void:
	var player := LabFilesKit.player_of(self)
	var tray := get_node(^"Tray") as Node3D
	var to := tray.to_local(player.camera.global_position) if player != null else Vector3(0, 0, 1)
	for i: int in _places.size():
		var way := to - _places[i]
		var wanted := atan2(-way.x, -way.z)
		if _shaken > 0.0:
			wanted += sin(_shaken * 6.0 + i * 1.9) * _shaken * 2.4
		_turns[i] = lerp_angle(_turns[i], wanted, 1.0 - exp(-(3.0 + i % 4) * delta))
		_needles.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _turns[i]), _places[i] + Vector3(0, 0.0155, 0)))
