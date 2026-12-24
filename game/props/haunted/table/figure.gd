extends Prop
## Somebody among the roses, whom only spirit light shows. She goes on
## gardening, then looks up.

var _ghost: HauntedGhost
var _was_seen := false


func _ready() -> void:
	_ghost = HauntedGhost.add_to(self, "stranger")


func _process(_delta: float) -> void:
	var light := HauntedLantern.shining_on(self, global_position + Vector3.UP, 4.6)
	if light > 0.35 and not _was_seen:
		_was_seen = true
		_ghost.watches = false
		_ghost.appear(1.6, 0.6)
		sound("haunted_table_sigh", Vector3(0, 1.4, 0), -12.0)
		create_tween().tween_callback(func() -> void: _ghost.watches = true).set_delay(2.5)
	elif light <= 0.0 and _was_seen:
		_was_seen = false
		_ghost.fade(1.0)
