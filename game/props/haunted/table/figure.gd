extends Prop
## Somebody among the roses, whom only spirit light shows.

var _ghost: HauntedGhost
var _was_seen := false


func _ready() -> void:
	_ghost = HauntedGhost.add_to(self, "stranger")


func _process(_delta: float) -> void:
	var light := HauntedLantern.shining_on(self, global_position + Vector3.UP, 4.6)
	if light > 0.35 and not _was_seen:
		_was_seen = true
		_ghost.watches = false
		_ghost.appear(3.0, 0.35)
	elif light <= 0.0 and _was_seen:
		_was_seen = false
		_ghost.fade(1.0)
