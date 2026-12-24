class_name WhiteRoomBathRobe
extends Node3D
## A dressing gown, hanging or worn. Whoever wears one sees its cuffs, and
## mirrors show the gown with nobody in it.

const GROUP := &"white_room_robes"
const WORN := ^"WhiteRoomRobe"
const CUFFS := ^"WhiteRoomCuffs"

var _player: Player


## The id of the gown the player has on, or "".
static func worn(node: Node) -> String:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player if node.is_inside_tree() else null
	var robe := player.get_node_or_null(WORN) if player != null else null
	return String(robe.get_meta(&"id")) if robe != null else ""


## Hanging cloth, `long` from the shoulders down. The origin is at the collar.
static func build(parent: Node3D, long: float, wide: float, paint: String, trim: String) -> void:
	var cloth := PenthouseRoom.cloth(paint)
	var body: Array[Vector2] = [Vector2(0.27 * wide, -long), Vector2(0.23 * wide, -long * 0.6), Vector2(0.2 * wide, -long * 0.35), Vector2(0.19 * wide, -0.16 * wide), Vector2(0.09 * wide, -0.04 * wide), Vector2(0.05 * wide, 0.0)]
	_mesh(parent, PenthouseRoom.folded(body, Vector2(1.0, 0.45), 8, 0.12, cloth), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var sleeve: Array[Vector2] = [Vector2(0.07 * wide, -0.62 * wide), Vector2(0.065 * wide, -0.35 * wide), Vector2(0.03 * wide, -0.08 * wide)]
		var arm := _mesh(parent, PenthouseRoom.folded(sleeve, Vector2(1, 0.85), 4, 0.1, cloth), Vector3(side * 0.17 * wide, 0, 0))
		arm.rotation.z = side * 0.13
		var cuff := _mesh(parent, Shapes.lathe(PackedVector2Array([Vector2(0.079 * wide, 0), Vector2(0.079 * wide, 0.07 * wide)]), PenthouseRoom.cloth(trim), 14), Vector3(side * 0.25 * wide, -0.62 * wide, 0))
		cuff.rotation.z = side * 0.13
		var lapel := PackedVector2Array([Vector2(side * 0.004, -0.42 * wide), Vector2(side * 0.075 * wide, -0.14 * wide), Vector2(side * 0.055 * wide, -0.01), Vector2(side * 0.02 * wide, -0.02)])
		_mesh(parent, Shapes.prism(lapel, 0.012, Blocks.material(trim)), Vector3(0, 0, 0.088 * wide)).rotation.x = -0.05
	_mesh(parent, Shapes.lathe(PackedVector2Array([Vector2(0.203 * wide, 0), Vector2(0.21 * wide, 0.02 * wide), Vector2(0.203 * wide, 0.04 * wide)]), Blocks.material(trim), 24, Vector2(1, 0.48)), Vector3(0, -maxf(long * 0.36, 0.2 * wide), 0))


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.position = at
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(made)
	return made


static func put_on(player: Player, id: String, paint: String, trim: String) -> void:
	take_off(player)
	var robe := WhiteRoomBathRobe.new()
	robe.name = String(WORN)
	robe.set_meta(&"id", id)
	robe.top_level = true
	robe._player = player
	player.add_child(robe)
	var body := Node3D.new()
	body.position.y = 1.46
	robe.add_child(body)
	build(body, 1.3, 1.0, paint, trim)
	WhiteRoomBathFitting.merge_parts(body)
	for mesh: Node in robe.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
	var cuffs := Node3D.new()
	cuffs.name = String(CUFFS)
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * 0.36, -0.42, -0.12)
		var to := Vector3(side * 0.27, -0.29, -0.46)
		_mesh(cuffs, Shapes.tube(PackedVector3Array([from, from.lerp(to, 0.5) + Vector3(0, -0.02, 0), to]), 0.062, Blocks.material(paint), 16), Vector3.ZERO)
		_mesh(cuffs, Shapes.tube(PackedVector3Array([from.lerp(to, 0.8), from.lerp(to, 1.03)]), 0.069, Blocks.material(trim), 16), Vector3.ZERO)
	for mesh: Node in cuffs.get_children(): # The gown in the glass has its own.
		(mesh as MeshInstance3D).layers = HotelBallMirror.GLASS_LAYER
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.camera.add_child(cuffs)
	robe._process(0.0)
	player.get_tree().call_group(GROUP, &"show_robe")


static func take_off(player: Player) -> void:
	for old: Node in [player.get_node_or_null(WORN), player.camera.get_node_or_null(CUFFS)]:
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	if player.is_inside_tree():
		player.get_tree().call_group(GROUP, &"show_robe")


func _process(_delta: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, _player.yaw + PI), _player.global_position)
	var cuffs := _player.camera.get_node_or_null(CUFFS) as Node3D
	if cuffs != null:
		cuffs.visible = _player.station == null
