extends HauntedProp
## A drum under black cloth, beaten once for each year. It keeps count of the
## player's beats, and gives one more when nobody is looking.

var beats := 0

var _skin: Node3D


func _ready() -> void:
	_skin = pivot(Vector3(0, 0.62, 0))
	cylinder(0.228, 0.012, Vector3.ZERO, "#d2c3a0 r0.75", _skin)
	for i: int in 2: # Sticks, crossed on the skin.
		var stick := pivot(Vector3(0, 0.012, 0.05), _skin)
		stick.rotation.y = 0.5 - i * 1.1
		tube([Vector3(-0.2, 0.006 + 0.008 * i, 0), Vector3(0.17, 0.006 + 0.008 * i, 0)], 0.0065, "haunted_wood", stick)
		part(HauntedShapes.sphere(Vector3(0.045, 0.032, 0.032), Blocks.material("haunted_velvet_black"), 12), Vector3(0.19, 0.012 + 0.008 * i, 0), stick)
	handle("Beat the drum", Vector3(0.5, 0.2, 0.5), Vector3(0, 0.62, 0), func(_by: Player) -> void: beat())
	HauntedHouse.behind_back(self, 9.0, Vector3(0, 0.6, 0), func() -> void:
		if beats > 0:
			beats = 0
			beat(-7.0)
			beats = 0)


func beat(volume := -2.0) -> void:
	beats += 1
	sound("haunted_parlor_drum", Vector3(0, 0.62, 0), volume, randf_range(0.97, 1.03))
	var tween := create_tween()
	tween.tween_property(_skin, ^"position:y", 0.616, 0.03)
	tween.tween_property(_skin, ^"position:y", 0.62, 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
