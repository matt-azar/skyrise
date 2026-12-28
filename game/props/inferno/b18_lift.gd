extends Prop
## Keeps the elevator at the bottom open while somebody is on B18, so that its light shows from
## anywhere on the ice.

var _since := 0.0


func _process(delta: float) -> void:
	_since += delta
	if _since < 1.0:
		return
	_since = 0.0
	var floors := FloorManager.containing(self)
	var elevator := Finale.of(self).elevator()
	if floors.level == Finale.BOTTOM and elevator.visible and elevator.level == Finale.BOTTOM:
		elevator.open_doors()
