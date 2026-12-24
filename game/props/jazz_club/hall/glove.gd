extends Prop
## A lady's evening glove, dropped at the edge of the dance floor. It is still warm.

var taken := false

var _glove: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_glove = part(BarMesh.shared("jazz_hall_glove", _make), Vector3.ZERO)
	_handle = handle("Pick up the glove", Vector3(0.36, 0.08, 0.2), Vector3(0, 0.04, 0), func(player: Player) -> void:
		var held := Held.new(&"glove", "Evening glove", Vector3(0.3, 0.03, 0.1))
		Blocks.add_mesh(held, "Glove", BarMesh.shared("jazz_hall_glove", _make), Vector3.ZERO)
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 1.2, 0)), Vector3(0.18, -0.2, -0.42))
		held.verb = "Look for a name"
		held.on_use = func(by: Player) -> void: Captions.say(by, "Orange blossom. No name. It is still warm.", 4.0)
		Hands.of(player).take(held)
		sound("bowling_bar_cloth", Vector3.ZERO, -16.0)
		_show(true)
		_handle.collision_layer = 0
		# There were always two.
		var club := Lull.of(self)
		if club != null:
			club.when_unseen(self, Vector3.ZERO, func() -> void: _show(false)))


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(gone: bool) -> void:
	taken = gone
	_glove.visible = not gone
	_handle.collision_layer = 0 if gone else Interactable.LAYER


func _make() -> Mesh:
	const SATIN := "#dfd2bc r0.38"
	var home := Node3D.new()
	tube([Vector3(-0.17, 0.014, 0.012), Vector3(-0.08, 0.016, 0.0), Vector3(0.02, 0.016, 0.004)] as Array[Vector3], 0.026, SATIN, home)
	rounded(Vector3(0.08, 0.022, 0.07), 0.01, Vector3(0.05, 0.012, 0.006), SATIN, home)
	for i: int in 4:
		tube([Vector3(0.08, 0.012, -0.018 + i * 0.016), Vector3(0.115, 0.017, -0.026 + i * 0.021), Vector3(0.14 - absf(i - 1.5) * 0.01, 0.009, -0.034 + i * 0.024)] as Array[Vector3], 0.0085, SATIN, home)
	tube([Vector3(0.03, 0.012, 0.03), Vector3(0.055, 0.014, 0.055), Vector3(0.085, 0.01, 0.066)] as Array[Vector3], 0.0095, SATIN, home)
	for i: int in 3:
		ball(0.004, Vector3(-0.13 + i * 0.022, 0.04, 0.006), "#c77a55 r0.3 m0.9", home)
	for child: Node in home.get_children():
		var bit := child as MeshInstance3D
		if bit.position.y < 0.013 or bit.mesh is ArrayMesh:
			bit.position.y -= 0.004
	var made := BarMesh.merge(home).mesh
	home.free()
	return made
