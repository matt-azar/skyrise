extends AtticRoller
## The rolling steps by the tall shelves. The player can climb up for a look at
## the top one.

const Understudies := preload("res://game/props/tv_studio/dock/understudies.gd")


func _ready() -> void:
	super()
	var climb := station("Climb up and look", "[Esc]  Climb down", Vector3(0.5, 0.9, 0.12), Vector3(0, 0.75, 0.62), Vector3(0, 2.98, 0.3), Vector3(0, 2.62, -0.9))
	climb.field_of_view = 62.0
	climb.began.connect(func() -> void:
		_push.enabled = false
		sound("tv_attic_creak", Vector3.UP, -8.0)
		get_tree().call_group(Understudies.GROUP, &"looked_at"))
	climb.finished.connect(func() -> void: _push.enabled = true)
