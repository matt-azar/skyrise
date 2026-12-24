extends Prop
## The poncho, which can be compared "to nothing but a large door mat", on its peg.

var _mat: Node3D
var _handle: Interactable


func _ready() -> void:
	var peg := cylinder(0.012, 0.12, Vector3(0, 1.73, 0.05), "#4a3524 r0.75")
	peg.rotation.x = PI / 2.0 - 0.25
	box(Vector3(0.16, 0.09, 0.02), Vector3(0, 1.71, 0.01), "moby_beam_loose")
	_mat = pivot(Vector3(0, 1.30, 0.045))
	var hung := MobyInnParts.add(self, "mat", Vector3.ZERO, _mat)
	hung.basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI / 2.0)
	hung.scale = Vector3.ONE * 0.9
	_handle = handle("Try on the door mat", Vector3(0.75, 1.0, 0.16), Vector3(0, 1.30, 0.08), _on_used)


func _on_used(player: Player) -> void:
	sound("moby_inn_tags", Vector3(0, 1.4, 0.1), -6.0)
	if not _mat.visible:
		if Hands.has(self, "door_mat"):
			Hands.of(player).discard()
		_show(true)
		return
	_show(false)
	var worn := Held.new(&"door_mat", "Door mat, worn", Vector3(0.9, 0.08, 0.7))
	var cloth := MobyInnParts.loose("mat")
	worn.add_child(cloth)
	worn.pose = Transform3D(Basis.from_euler(Vector3(0.55, 0, 0)), Vector3(0, -0.52, -0.46))
	worn.verb = "Shake the tags"
	worn.on_use = func(by: Player) -> void: Sounds.play(by.camera, "moby_inn_tags", Vector3(0, -0.4, -0.3), -8.0, randf_range(0.9, 1.1))
	Hands.of(player).take(worn)
	worn.tree_exited.connect(_on_gone, CONNECT_ONE_SHOT)
	Captions.say(self, "“Uncommonly shaggy and thick, and I thought a little damp.” The tags tinkle. You look at the glass, and you take it back off as soon as you decently can.")


## Whatever became of it, there is always one on the peg.
func _on_gone() -> void:
	if is_inside_tree():
		_show.call_deferred(true)


func _show(now: bool) -> void:
	_mat.visible = now
	_handle.prompt = "Try on the door mat" if now else "Hang up the door mat"
