extends Prop
## A film can with no label, left on a seat.

var _here := true
var _can: Interactable


func _ready() -> void:
	remember()
	_can = handle("Take the film can", Vector3(0.38, 0.1, 0.38), Vector3(0, 0.04, 0), _take)
	_can.add_child(Reels.can(Theater.UNLABELED))
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	Hands.of(player).take(Reels.held(Theater.UNLABELED))
	sound("film_can", Vector3.ZERO, -10.0)
	fact("unlabeled_reel")
	_set_here(false)


func _set_here(here: bool) -> void:
	_here = here
	_can.visible = here
	_can.enabled = here


func capture() -> bool:
	return _here


## A can that is not on the projector has found its way back to its seat.
func restore(state: bool) -> void:
	var theater := Theater.of(self)
	_set_here(state or theater == null or theater.reel != Theater.UNLABELED)
