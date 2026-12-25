class_name FinaleAct
extends Prop
## The one act that a level of the finale asks for. Each level has one of these.
##
## An act takes a minute or two and can't be failed. It never depends on sound alone,
## or on carrying anything. Extend this, call `finish()` when it is done, and say in
## `focus()` what the player should turn to next. `_show_done()` puts everything as it
## is afterward, for a player who comes back.

var level := 0


## The act of the level that is loaded, or null.
static func here(node: Node) -> FinaleAct:
	return node.get_tree().get_first_node_in_group(&"finale_act") as FinaleAct


func _ready() -> void:
	add_to_group(&"finale_act")
	level = FloorManager.containing(self).level
	_build()
	if is_done():
		_show_done()
	_wait_for_the_ride()


## A level is loaded while the elevator is still far below it. Until the player is up here,
## an act must not take them for somebody who fell out of the land.
func _wait_for_the_ride() -> void:
	var elevator := Finale.of(self).elevator()
	if elevator.destination != 0 and is_physics_processing():
		set_physics_process(false)
		elevator.arrived.connect(func(_level: int) -> void: set_physics_process(true), CONNECT_ONE_SHOT)


func is_done() -> bool:
	return Finale.act_is_done(level)


func finish() -> void:
	Finale.of(self).finish(level)


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Where the player is, seen from this prop.
func player_at() -> Vector3:
	return to_local(player().global_position)


func say(text: String) -> void:
	player().hint_changed.emit(text)


## In the world.
func focus() -> Vector3:
	return global_position + Vector3.UP


## Makes the parts. Called once, before `_show_done`.
func _build() -> void:
	pass


func _show_done() -> void:
	pass
