class_name P84Kneel
extends ActivityStation
## A flame in the dust. Whoever uses it kneels to it for as long as they hold the key.

var _from := Vector3.ZERO


func _init() -> void:
	super()
	view = Marker3D.new()
	add_child(view)


func use(by: Player) -> void:
	# From the side the player came from, close enough to reach it.
	var way := by.global_position - global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.2 else Vector3.LEFT
	_from = way
	view.global_transform = Transform3D(Basis.IDENTITY, global_position + way * 0.80 + Vector3.UP * 0.80).looking_at(global_position + Vector3.UP * 0.16 - way * 0.06)
	super(by)


## The way from the flame to whoever kneels there.
func side() -> Vector3:
	return _from
