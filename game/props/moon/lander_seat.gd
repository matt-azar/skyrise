class_name MoonLanderSeat
extends PierSeat
## The commander's place in Katydid, reached by the ladder. In the air there is no
## stepping out: Esc asks the ship, which sets herself down first.

signal wants_out

var _forced := false


static func on_ladder(to: Prop, mount: Node3D) -> MoonLanderSeat:
	var made := MoonLanderSeat.new()
	made.name = "Station"
	made.prompt = "Climb aboard"
	made.position = Vector3(0, 1.25, 3.42)
	made.process_priority = -1
	to.add_child(made)
	Blocks.add_shape(made, "Shape", Vector3(0.6, 1.7, 0.5), Vector3.ZERO)
	made.view = Marker3D.new()
	mount.add_child(made.view)
	made.turn_limit = Vector2(165, 80)
	return made


func leave() -> void:
	if player == null or _forced or not is_inside_tree() or not player.is_inside_tree():
		super()
		return
	wants_out.emit()


func let_go() -> void:
	_forced = true
	leave()
	_forced = false


func face(toward: Vector2) -> void:
	_look = toward
	view.rotation = Vector3(toward.y, toward.x, 0)


func _exit_tree() -> void:
	_forced = true
	super()
	_forced = false
