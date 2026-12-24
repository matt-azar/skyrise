class_name FreightSpot
extends Node3D
## A place that holds one thing: a scale's pan, a counter, a bed of a cart.
## Whatever the player carries can be set there and taken again.

signal changed

## The prompt when the player carries something, with %s for its name.
var offer := "Put %s here"
var accepts := Callable() # Given a Held, says if it may lie here. Anything may, if not set.
var item: Held
var hold: FreightHandle
var locked := false


static func add(parent: Node3D, at: Vector3, reach: Vector3, new_offer := "") -> FreightSpot:
	var made := FreightSpot.new()
	made.position = at
	if not new_offer.is_empty():
		made.offer = new_offer
	parent.add_child(made)
	made.hold = FreightHandle.add(made, reach, Vector3.UP * reach.y / 2.0, made._ask, made._use)
	return made


func put(new_item: Held) -> void:
	item = new_item
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	add_child(item)
	item.transform = Transform3D.IDENTITY
	item.visible = true
	if item.has_node(^"Tag"):
		(item.get_node(^"Tag") as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.004, item.size.z / 2.0 + 0.07))
	Blocks.light_from_probes(item)
	changed.emit()


func take() -> Held:
	var taken := item
	item = null
	if taken != null:
		remove_child(taken)
	changed.emit()
	return taken


func clear() -> void:
	var gone := take()
	if gone != null:
		gone.queue_free()


func capture() -> Dictionary:
	return FreightGoods.pack(item)


func restore(state: Dictionary) -> void:
	if item != null:
		clear()
	if not state.is_empty():
		put(FreightGoods.unpack(state))


func _ask(player: Player) -> String:
	if locked:
		return ""
	if item != null:
		return "Take " + FreightGoods.called(item)
	var held := Hands.of(player).item
	if held == null or (accepts.is_valid() and not accepts.call(held)):
		return ""
	return offer % FreightGoods.called(held)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if item != null:
		var taken := take()
		hands.take(taken)
		Sounds.play(self, "freight_shelf_take", Vector3.ZERO, -14.0)
	else:
		put(hands.give())
		Sounds.play(self, "freight_shelf_put", Vector3.ZERO, -12.0)
