extends Prop
## A whistle on a hook. The origin is the hook, on a wall facing +Z.

var _here: Node3D
var _use: Interactable


func _ready() -> void:
	_here = _look()
	_here.position = Vector3(0, -0.13, 0.035)
	add_child(_here)
	tube([Vector3(-0.022, -0.118, 0.035), Vector3(-0.012, -0.05, 0.02), Vector3(0, 0.012, 0.03), Vector3(0.012, -0.05, 0.02), Vector3(0.022, -0.118, 0.035)],
			0.0025, "#e4572e r0.7", _here).position = Vector3(0, 0.13, -0.035)
	_use = handle("Take the whistle", Vector3(0.14, 0.24, 0.08), Vector3(0, -0.08, 0.04), _take)


static func _look() -> Node3D:
	var made := Node3D.new()
	var chrome := Blocks.material("chrome")
	var parts := [
		[Shapes.tube(PackedVector3Array([Vector3(0, 0, -0.009), Vector3(0, 0, 0.009)]), 0.013, chrome, 14), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.03, 0.009, 0.014), "chrome"), Vector3(0.022, 0.008, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.012, 0.01, 0), Vector3(-0.02, 0.014, 0), Vector3(-0.022, 0.006, 0)]), 0.0015, chrome, 6), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.008, 0.004, 0.012), "#111214 r0.8"), Vector3(0.012, 0.0125, 0)],
	]
	var node := MeshInstance3D.new()
	node.mesh = GymCourtMeshes.merge(parts)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(node)
	return made


func _take(player: Player) -> void:
	if not _here.visible:
		if Hands.has(self, "whistle"):
			Hands.of(player).discard()
			_set_here(true)
		return
	_set_here(false)
	var held := Held.new(&"whistle", "Whistle", Vector3(0.06, 0.03, 0.03))
	held.verb = "Blow it"
	held.pose = Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.1, -0.17, -0.34))
	var look := _look()
	look.position.y = 0.014
	held.add_child(look)
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "gym_court_whistle", Vector3(0, -0.1, -0.2), -7.0, randf_range(0.98, 1.02))
		GymClub.tell(by, &"whistle")
	Hands.of(player).take(held)


func _set_here(here: bool) -> void:
	_here.visible = here
	_use.prompt = "Take the whistle" if here else "Hang up the whistle"
	sound("clink", Vector3.ZERO, -16.0, 1.4)
