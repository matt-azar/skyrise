class_name Hands
extends Node3D
## What the player carries: one thing at a time, in front of the camera.
##
## F uses it and Q puts it down. A thing put down falls, can be picked up again,
## and stays until the player leaves the floor.

const USE := &"use_held"

var item: Held

var _player: Player
var _sway := Vector3.ZERO
var _last := Basis.IDENTITY


static func of(player: Player) -> Hands:
	var found := player.camera.get_node_or_null(^"Hands") as Hands
	if found == null:
		found = Hands.new()
		found.name = "Hands"
		found._player = player
		player.camera.add_child(found)
	return found


## What the player near a node is carrying, or null.
static func carried(from: Node) -> Held:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	return of(player).item if player != null else null


## True if they carry something whose id is `id`, or starts with it and a colon.
static func has(from: Node, id: String) -> bool:
	var held := carried(from)
	return held != null and (held.id == id or String(held.id).begins_with(id + ":"))


func _init() -> void:
	if not InputMap.has_action(USE):
		InputMap.add_action(USE, 0.2)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F
		InputMap.action_add_event(USE, key)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(USE, click)
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_Y
		InputMap.action_add_event(USE, pad)


## Takes something, putting down whatever was carried before.
func take(new_item: Held) -> void:
	if item != null:
		put_down()
	item = new_item
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	add_child(item)
	item.transform = item.pose
	Blocks.light_from_probes(item)
	describe()


## Hands the item over to whoever asked. It leaves the player's hands.
func give() -> Held:
	var given := item
	item = null
	if given != null:
		remove_child(given)
	describe()
	return given


func discard() -> void:
	var gone := give()
	if gone != null:
		gone.queue_free()


## Sets the item down on the table or shelf the player looks at, or drops it.
func put_down() -> Dropped:
	var floors := get_tree().root.find_children("*", "FloorManager", true, false)
	if item == null or floors.is_empty() or (floors[0] as FloorManager).floor_root == null:
		return null
	var ahead := -global_basis.z
	var query := PhysicsRayQueryParameters3D.create(
			global_position, global_position + ahead * Player.REACH, 1, [_player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var dropped := Dropped.new(give())
	(floors[0] as FloorManager).floor_root.add_child(dropped)
	var start := global_position + ahead * 0.45 - Vector3.UP * 0.15
	if not hit.is_empty() and (hit.normal as Vector3).y > 0.8:
		start = hit.position + Vector3.UP * 0.005
	else:
		if not hit.is_empty(): # Not through a wall.
			start = global_position.lerp(hit.position, 0.5)
		dropped.linear_velocity = ahead * 0.8 + _player.velocity
	dropped.global_transform = Transform3D(Basis(Vector3.UP, _player.yaw), start)
	return dropped


## Updates the reminder in the corner. Call after changing an item's words.
func describe() -> void:
	if not is_inside_tree():
		return
	if item == null:
		Captions.carry(self, "")
		return
	var words := item.title
	if not item.verb.is_empty():
		words += "     [F]  " + item.verb
	Captions.carry(self, words + "     [Q]  Put down")


func _unhandled_input(event: InputEvent) -> void:
	if item == null or _player.station != null or _player.frozen:
		return
	if event.is_action_pressed(USE) and item.on_use.is_valid():
		item.on_use.call(_player)
	elif event.is_action_pressed(&"extra"):
		put_down()


func _process(delta: float) -> void:
	if item == null:
		return
	visible = _player.station == null
	# Lag a little behind quick turns, as hands do.
	var turned := (_last.inverse() * global_basis).get_euler()
	_last = global_basis
	_sway = _sway.lerp(Vector3(turned.y, -turned.x, 0) * 0.4, 1.0 - exp(-10.0 * delta))
	item.position = item.pose.origin + _sway.limit_length(0.05)


## A thing lying where the player put it.
class Dropped extends RigidBody3D:
	var item: Held

	func _init(new_item: Held) -> void:
		item = new_item
		name = "Dropped"
		mass = item.mass
		collision_layer = 0 # Never in the way of walking.
		collision_mask = 1
		continuous_cd = true
		linear_damp = 0.4
		angular_damp = 2.0
		item.transform = Transform3D.IDENTITY
		add_child(item)
		Blocks.add_shape(self, "Shape", item.size, Vector3.UP * item.size.y / 2.0)
		var handle := Interactable.new()
		handle.prompt = "Pick up " + item.title.to_lower()
		add_child(handle)
		Blocks.add_shape(handle, "Shape", item.size.max(Vector3.ONE * 0.1), Vector3.UP * item.size.y / 2.0)
		handle.used.connect(func(player: Player) -> void:
			Hands.of(player).take(item)
			queue_free())
