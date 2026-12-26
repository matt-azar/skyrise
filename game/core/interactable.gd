class_name Interactable
extends Area3D
## Something the player can look at and use. Give it a collision shape.

signal used(player: Player)

const LAYER := 2
## Things with such a prompt also work when something is thrown at them.
const KNOCKED := "^(Ring |Knock|Strike the (gong|bell)|Switch|Press the ((call |door )?button|doorbell|buzzer)|Turn o(n|ff) .*(lamp|light|bulb|sign|television|radio|fan|lantern))"

static var _knocked := RegEx.create_from_string(KNOCKED)

@export var prompt := "Use"
@export var enabled := true


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false


func use(player: Player) -> void:
	if enabled:
		used.emit(player)


## Something thrown by the player hit it. Stations and seats need the player there.
func is_knocked() -> bool:
	return enabled and not self is ActivityStation and not self is Seat and _knocked.search(prompt) != null
