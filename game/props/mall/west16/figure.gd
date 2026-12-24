extends RefCounted
## Somebody in a long coat, seen only by some cameras. Kept on the layer that
## the theater also hides from the player.

const LAYER := 6


static func build(player: Player) -> Node3D:
	player.camera.set_cull_mask_value(LAYER, false)
	var figure := Node3D.new()
	var coat := "#2c3038 r0.95"
	var parts: Array[Array] = [
		[Shapes.lathe(PackedVector2Array([Vector2(0.21, 0.42), Vector2(0.2, 0.44), Vector2(0.17, 0.9), Vector2(0.175, 1.15), Vector2(0.2, 1.36), Vector2(0.17, 1.45), Vector2(0.06, 1.52), Vector2(0.05, 1.56)]), Blocks.material(coat), 20, Vector2(1.1, 0.72)), Vector3.ZERO],
		[Shapes.sphere(Vector3(0.18, 0.25, 0.21), Blocks.material("#1c1714 r0.95")), Vector3(0, 1.66, 0.02)],
		[Shapes.sphere(Vector3(0.15, 0.19, 0.12), Blocks.material("#a08070 r0.8")), Vector3(0, 1.645, -0.055)],
	]
	for side: float in [-1.0, 1.0]:
		parts.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.2, 1.38, 0), Vector3(side * 0.27, 1.08, 0.01), Vector3(side * 0.26, 0.8, -0.05)]), 0.055, Blocks.material(coat)), Vector3.ZERO])
		parts.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.09, 0.5, 0), Vector3(side * 0.09, 0.04, 0)]), 0.065, Blocks.material("#1a1c22 r0.95")), Vector3.ZERO])
		parts.append([Blocks.rounded_mesh(Vector3(0.1, 0.08, 0.26), 0.03, "#141210 r0.6"), Vector3(side * 0.09, 0.04, -0.05)])
	for made: Array in parts:
		var part := MeshInstance3D.new()
		part.mesh = made[0]
		part.position = made[1]
		part.layers = 1 << (LAYER - 1)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		figure.add_child(part)
	return figure


## Stands the figure where the player is, turned the way they look.
static func follow(figure: Node3D, player: Player) -> void:
	figure.global_transform = Transform3D(Basis(Vector3.UP, player.yaw), player.global_position)
