class_name RomeTiringWorn
extends Node3D
## What the player has on from the wardrobe. Its edges show at the sides of the view, and
## a hat's brim at the top. Whatever holds the clothes shows itself again through the group.

const GROUP := &"rome_tiring_wardrobe"
const NAME := ^"RomeTiringWorn"

var garment := ""
var hat := ""

var _player: Player


## What the player has on, or null.
static func of(node: Node) -> RomeTiringWorn:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player if node.is_inside_tree() else null
	return player.camera.get_node_or_null(NAME) as RomeTiringWorn if player != null else null


static func garment_on(node: Node) -> String:
	var worn := of(node)
	return worn.garment if worn != null else ""


static func hat_on(node: Node) -> String:
	var worn := of(node)
	return worn.hat if worn != null else ""


## Puts something on, or takes it off if it is on already. Returns whether it is on now.
static func change(player: Player, id: String) -> bool:
	var worn := player.camera.get_node_or_null(NAME) as RomeTiringWorn
	if worn == null:
		worn = RomeTiringWorn.new()
		worn.name = String(NAME)
		worn._player = player
		player.camera.add_child(worn)
	var on := true
	if RomeTiringClothes.HATS.has(id):
		on = worn.hat != id
		worn.hat = id if on else ""
	else:
		on = worn.garment != id
		worn.garment = id if on else ""
	Captions.say(player, String(RomeTiringClothes.HATS[id][2] if RomeTiringClothes.HATS.has(id) else RomeTiringClothes.GARMENTS[id][4]) if on else "You hang it up again.")
	worn._show()
	player.get_tree().call_group(GROUP, &"show_clothes")
	return on


static func strip(node: Node) -> void:
	var worn := of(node)
	if worn != null:
		worn.get_parent().remove_child(worn)
		worn.queue_free()


func _show() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	var parts: Array = []
	if not garment.is_empty():
		var look := RomeTiringClothes.GARMENTS[garment]
		for side: float in [-1.0, 1.0]: # Two folds of it, at the bottom of what one can see.
			var fold := func(u: float, v: float) -> Vector3:
				return Vector3(side * (0.5 - u * 0.27 + 0.05 * v), -0.25 - 0.1 * u - v * 0.42 + 0.015 * sin(u * 14.0), -0.46 + 0.12 * u + 0.02 * sin(u * 17.0) + v * 0.06)
			parts.append([RomeTiringShapes.sheet(18, 6, fold), Vector3.ZERO, String(look[0])])
			var edge: Array[Vector3] = []
			for i: int in 7:
				edge.append(fold.call(1.0, i / 6.0) as Vector3)
			parts.append([RomeTiringShapes.bar(edge, 0.009), Vector3.ZERO, String(look[1])])
	if hat in ["felt", "feather", "top", "helmet", "hood", "pot", "veil", "laurel", "nightcap"]:
		var color := Color(String(RomeTiringClothes.HATS[hat][0]))
		var low: float = {"felt": 0.2, "hood": 0.185, "pot": 0.17, "veil": 0.2, "laurel": 0.235, "nightcap": 0.24}.get(hat, 0.225)
		var brim := func(u: float, v: float) -> Vector3:
			var angle := (u - 0.5) * 2.6
			return Vector3(sin(angle) * (0.3 + 0.04 * v), low + 0.16 * v - 0.05 * (1.0 - cos(angle)) * (2.6 if hat in ["hood", "pot", "veil"] else -0.6), -0.3 * cos(angle) - 0.03 * v)
		if hat == "laurel":
			for i: int in 7:
				parts.append([RomeTiringShapes.ball(0.026, 0.008, 0.06, 6), Transform3D(Basis.from_euler(Vector3(0.4, i * 1.1, 0.3)), brim.call(0.1 + i * 0.13, 0.0) as Vector3), color])
		else:
			parts.append([RomeTiringShapes.sheet(20, 3, brim), Vector3.ZERO, color.darkened(0.35)])
	if parts.is_empty():
		return
	var shown := MeshInstance3D.new()
	shown.mesh = RomeTiringShapes.joined(parts)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	Blocks.light_from_probes(self)


func _process(_delta: float) -> void:
	visible = _player.station == null
