class_name Cartridges
## Home cartridges in the hand and on their shelves.

const ID := "cartridge:"


static func add_to(shelf: ArcadeStock, game: String, at: Transform3D) -> void:
	shelf.add_piece(StringName(ID + game), ArcadeMemories.title(game) + " cartridge", at, HomeSystems.CART,
			func(kit: ModelKit) -> void: HomeSystems.cartridge(kit, game), "Blow on the contacts", _blow)


## The game on the cartridge the player holds, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).trim_prefix(ID) if item != null and String(item.id).begins_with(ID) else ""


static func _blow(player: Player) -> void:
	var item := Hands.of(player).item
	item.data["blown"] = true
	Sounds.play(player, "museum_lab_hiss", Vector3(0, 1.5, -0.3), -14.0, 1.7)
	Captions.say(player, "That never helped. It always helped.")
	var tween := item.create_tween()
	tween.tween_property(item, "rotation:x", item.pose.basis.get_euler().x + 0.5, 0.15)
	tween.tween_property(item, "rotation:x", item.pose.basis.get_euler().x, 0.35)
