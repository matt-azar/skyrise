class_name LibWallsTube
extends Prop
## A speaking tube to the Reading Room. Blowing into it sounds the whistle at the
## other end, above the paneling.

const OUTLET := Vector3(5.0, 2.45, 1.7) # On the plan, in the Reading Room.


func _ready() -> void:
	var plug := pivot(Vector3(0, 1.485, 0.155))
	plug.rotation.x = deg_to_rad(28)
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.05, 0.01), Vector2(0.02, 0.02), Vector2(0.012, 0.045), Vector2(0, 0.05)], Vector3.ZERO, "lib_oak_dark_loose", plug)
	words("READING ROOM", 0.0125, Vector3(0, 1.36, 0.0295), Color("1c1a18"), "serif_bold").visibility_range_end = 6.0
	handle("Blow the whistle", Vector3(0.22, 0.4, 0.2), Vector3(0, 1.48, 0.1), func(_player: Player) -> void:
		var pull := create_tween().set_trans(Tween.TRANS_SINE)
		pull.tween_property(plug, ^"position", Vector3(-0.09, 1.285, 0.105), 0.25)
		pull.tween_callback(func() -> void: sound("hotel_odd_whistle", to_local(Vector3(OUTLET.x, global_position.y + OUTLET.y, OUTLET.z)), -4.0, 0.8))
		pull.tween_interval(1.2)
		pull.tween_property(plug, ^"position", Vector3(0, 1.485, 0.155), 0.25))
