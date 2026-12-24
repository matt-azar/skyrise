class_name RomeTiberWreath
extends Node3D
## Something for the player's own head: Caesar's coronet, or a paper laurel. While it is
## worn its leaves show along the top of the view. F takes it off again.

const LEAVES := "res://art/models/rome_tiber_crown/rome_tiber_crown.glb"

var gilt := true

var _player: Player


## The wreath as something to carry. F puts it on.
static func held(is_gilt: bool) -> Held:
	var made := Held.new(&"rome_tiber_crown" if is_gilt else &"rome_tiber_laurel", "Coronet" if is_gilt else "Paper laurel", Vector3(0.21, 0.07, 0.24))
	made.verb = "Wear it"
	made.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.3, 0)), Vector3(0.15, -0.24, -0.45))
	made.add_child(leaves(is_gilt))
	made.on_use = func(player: Player) -> void:
		Hands.of(player).discard()
		wear(player, is_gilt)
	return made


static func leaves(is_gilt: bool) -> Node3D:
	var made := (load(LEAVES) as PackedScene).instantiate() as Node3D
	if not is_gilt:
		for node: Node in made.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_override = Blocks.material("#55703a r0.95")
	return made


static func worn_by(player: Player) -> RomeTiberWreath:
	var found := player.camera.get_node_or_null(^"Wreath") as RomeTiberWreath
	return found if found != null and not found.is_queued_for_deletion() else null


static func wear(player: Player, is_gilt: bool) -> void:
	var before := worn_by(player)
	if before != null:
		before.name = "OldWreath"
		before.queue_free()
	var made := RomeTiberWreath.new()
	made.name = "Wreath"
	made.gilt = is_gilt
	made._player = player
	made.add_child(leaves(is_gilt))
	player.camera.add_child(made)
	Blocks.light_from_probes(made)


func _ready() -> void:
	position = Vector3(0, 0.054, 0.0)
	rotation = Vector3(-0.10, PI, 0)
	scale = Vector3.ONE * 1.12
	Sounds.play(self, "rome_tiber_gilt" if gilt else "page", Vector3.ZERO, -10.0)
	Captions.carry(self, ("Coronet" if gilt else "Paper laurel") + "     [F]  Take it off")
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["crowned"] = gilt
		rome.tell(&"crowned", {"gilt": gilt})
		rome.tree_exiting.connect(queue_free)


func _unhandled_input(event: InputEvent) -> void:
	var hands := Hands.of(_player)
	if hands.item == null and _player.station == null and event.is_action_pressed(Hands.USE):
		get_viewport().set_input_as_handled()
		take_off()
		hands.take(held(gilt))


func take_off() -> void:
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["crowned"] = false
		rome.tell(&"uncrowned")
	Captions.carry(self, "")
	queue_free()
