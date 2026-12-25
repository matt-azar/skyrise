class_name WhiteRoomBathRobe
extends Node3D
## A dressing gown, hanging or worn. Whoever wears one sees its cuffs, and
## mirrors show the gown with nobody in it.

const GROUP := &"white_room_robes"
const WORN := ^"WhiteRoomRobe"
const CUFFS := ^"WhiteRoomCuffs"
const LONG := 1.25 # The model's length.

var _player: Player


## The id of the gown the player has on, or "".
static func worn(node: Node) -> String:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player if node.is_inside_tree() else null
	var robe := player.get_node_or_null(WORN) if player != null else null
	return String(robe.get_meta(&"id")) if robe != null else ""


## Hanging cloth, `long` from the shoulders down. The origin is at the collar.
static func build(parent: Node3D, long: float, wide: float, paint: String, trim: String) -> void:
	var robe := WhiteRoomBathFitting.soft("white_room_robe", "white_room_robe", {"cloth": paint, "trim": trim})
	_mesh(parent, robe, Vector3.ZERO).scale = Vector3(wide, long / LONG, wide)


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
