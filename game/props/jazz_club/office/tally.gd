class_name LullOfficeTally
extends Prop
## A doorman's hand counter. It counts clicks. Left alone, it has counted once more.

var count := 112

var _figures: Label3D
var _lever: Node3D
var _left := -1.0


func _ready() -> void:
	remember()
	_figures = words("0112", 0.0125, Vector3(0, 0.0238, 0.006), Color("ece2c6"), "typed")
	_figures.rotation.x = -PI / 2.0
	_lever = pivot(Vector3(0.024, 0.014, -0.012))
	rounded(Vector3(0.022, 0.004, 0.012), 0.002, Vector3(0.01, 0.004, 0), "#c9c8c4 r0.25 m1", _lever)
	handle("Click the counter", Vector3(0.09, 0.06, 0.09), Vector3(0, 0.02, 0), func(_by: Player) -> void: click())
	_show()


func click() -> void:
	count = (count + 1) % 10000
	_show()
	sound("jazz_office_click", Vector3.ZERO, -4.0, randf_range(0.97, 1.04))
	var push := create_tween()
	push.tween_property(_lever, ^"rotation:z", -0.35, 0.04)
	push.tween_property(_lever, ^"rotation:z", 0.0, 0.09)
	_left = 0.0


func _show() -> void:
	_figures.text = "%04d" % count


## Once the player has gone and looks elsewhere, it goes up by one.
func _process(delta: float) -> void:
	if _left < 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var club := Lull.of(self)
	if player == null or club == null or player.global_position.distance_to(global_position) < 2.2 or club.is_watched(global_position):
		return
	_left += delta
	if _left > 4.0:
		_left = -1.0
		count = (count + 1) % 10000
		_show()
		sound("jazz_office_click", Vector3.ZERO, -10.0)


func capture() -> Variant:
	return count


func restore(state: Variant) -> void:
	count = int(state)
	_show()
