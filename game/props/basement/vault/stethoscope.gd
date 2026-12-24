extends Prop
## Dr. Finch's stethoscope on its hook. Carried to the vault door, it makes the
## lock's wheels easy to hear.

const ID := &"vault_stethoscope"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	box(Vector3(0.05, 0.08, 0.01), Vector3(0, 0.03, 0.005), "hotel_walnut")
	tube([Vector3(0, 0.03, 0.01), Vector3(0, 0.02, 0.05), Vector3(0, 0.035, 0.06)], 0.004, "steel")
	_shown = pivot(Vector3(0, 0.03, 0.045))
	_build(_shown)
	_handle = handle("Take the stethoscope", Vector3(0.24, 0.5, 0.1), Vector3(0, -0.15, 0.05), func(player: Player) -> void:
		if Hands.has(self, ID):
			Hands.of(player).discard()
			_show(true)
		else:
			Hands.of(player).take(held())
			Captions.say(self, "Cold, and still knotted the way the Doctor left it.")
			_show(false)
		sound("rustle", Vector3.ZERO, -12.0))
	Blocks.light_from_probes(self)


static func held() -> Held:
	var item := Held.new(ID, "Stethoscope", Vector3(0.12, 0.04, 0.2))
	item.verb = "Listen"
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.2, -0.12, -0.46))
	_build(item)
	item.on_use = func(player: Player) -> void:
		var from := player.camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * Player.REACH, 1, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
		var body := hit.get("collider") as Node
		if hit.is_empty():
			Captions.say(player, "Your own heart. Steady.")
		elif body is VaultDoor or (body != null and body.get_parent() is VaultDoor):
			Sounds.play(player, "vault_gate", Vector3.UP, -14.0, 0.8)
			Captions.say(player, "Twenty-two tons, resting. The dial would tell you more.")
		else:
			Sounds.play(player, "vault_knock", Vector3.UP, -26.0, 0.7)
			Captions.say(player, ["Pipes.", "Pipes, and under the pipes, sweeping.", "Nothing. Then a chair being moved, a long way down."][randi() % 3])
	return item


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.prompt = "Take the stethoscope" if here else "Hang up the stethoscope"


func _physics_process(_delta: float) -> void:
	if not _shown.visible and Engine.get_physics_frames() % 60 == 0 and not Hands.has(self, ID):
		_show(true)


static func _build(parent: Node3D) -> void:
	var rubber := Blocks.material("#1b1d1f r0.6")
	var paths: Array[Array] = [
		[Vector3(-0.055, 0.02, 0), Vector3(-0.06, -0.06, 0.005), Vector3(-0.03, -0.14, 0.01), Vector3(0, -0.18, 0.01), Vector3(0.012, -0.26, 0.01), Vector3(-0.01, -0.33, 0.012)],
		[Vector3(0.055, 0.02, 0), Vector3(0.06, -0.06, 0.005), Vector3(0.03, -0.14, 0.01), Vector3(0, -0.18, 0.01)]]
	for path: Array in paths:
		var node := MeshInstance3D.new()
		var points: PackedVector3Array = PackedVector3Array(path)
		node.mesh = Shapes.tube(points, 0.0045, rubber, 6)
		parent.add_child(node)
	for part: Array in [[0.02, 0.012, Vector3(-0.012, -0.345, 0.014)], [0.007, 0.012, Vector3(-0.05, 0.028, 0)], [0.007, 0.012, Vector3(0.05, 0.028, 0)]]:
		var bell := MeshInstance3D.new()
		bell.mesh = Blocks.cylinder_mesh(Vector3(part[0] * 2.0, part[1], part[0] * 2.0), "steel")
		bell.position = part[2]
		bell.rotation.x = PI / 2.0
		parent.add_child(bell)
