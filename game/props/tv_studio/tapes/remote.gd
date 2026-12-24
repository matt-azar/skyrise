extends Prop
## The remote for the wall of sets, on the table where it was left.

var _still: Node3D
var _handle: Interactable
var _taken: Held


func _ready() -> void:
	_still = pivot(Vector3.ZERO)
	_body(_still)
	_handle = handle("Take the remote", Vector3(0.12, 0.06, 0.22), Vector3(0, 0.02, 0), func(player: Player) -> void:
		_taken = Held.new(&"tv_remote", "Remote", Vector3(0.06, 0.03, 0.17))
		_taken.verb = "Next channel"
		_taken.pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.17, -0.2, -0.38))
		_body(_taken)
		_taken.on_use = _press
		Hands.of(player).take(_taken)
		sound("click", Vector3.ZERO, -14.0))


func _process(_delta: float) -> void:
	_still.visible = not is_instance_valid(_taken)
	_handle.enabled = _still.visible


static func _press(by: Player) -> void:
	Sounds.play(by.camera, "click", Vector3(0.1, -0.1, -0.3), -8.0, 1.3)
	for wall: Node in by.get_tree().get_nodes_in_group(&"tv_boss_wall"):
		if (wall as Node3D).global_position.distance_to(by.global_position) < 14.0:
			var which: int = wall.call(&"pointed_at", by)
			if which >= 0:
				wall.call(&"change", which)
				return
	Captions.say(by, "Out of range. It clicks anyway.")


func _body(parent: Node3D) -> void:
	rounded(Vector3(0.055, 0.022, 0.16), 0.006, Vector3(0, 0.011, 0), "#a87044 r0.4", parent)
	box(Vector3(0.046, 0.002, 0.14), Vector3(0, 0.0225, 0), "#d9cfb8 r0.4", parent)
	for i: int in 9:
		cylinder(0.005, 0.004, Vector3((i % 3 - 1) * 0.014, 0.025, -0.02 + (i / 3) * 0.018), "#14213d r0.4", parent)
	cylinder(0.009, 0.005, Vector3(0, 0.025, -0.05), "#c9652a r0.4", parent)
