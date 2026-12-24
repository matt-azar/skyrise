class_name GreenhouseCanWatch
extends Timer
## Tells the plants when the player picks up or puts down a watering can with
## water in it, so that a hundred plants need not each look.

signal changed(ready_to_pour: bool)

const CAN := &"greenhouse_can"

var pouring := false


## The one for the greenhouse that holds a node. Call from _ready() on.
static func of(from: Node) -> GreenhouseCanWatch:
	var garden := Garden.of(from)
	var found := garden.get_node_or_null(^"CanWatch") as GreenhouseCanWatch
	if found == null:
		found = GreenhouseCanWatch.new()
		found.name = "CanWatch"
		found.wait_time = 0.2
		found.autostart = true
		found.timeout.connect(found.look)
		garden.add_child(found)
	return found


## The can in the player's hands, if there is water in it.
static func can(from: Node) -> Held:
	var held := Hands.carried(from)
	return held if held != null and held.id == CAN and float(held.data.get("water", 0.0)) > 0.01 else null


func look() -> void:
	var now := can(self) != null
	if now != pouring:
		pouring = now
		changed.emit(now)
