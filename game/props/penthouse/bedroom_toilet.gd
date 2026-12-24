extends PenthouseRoom
## A toilet with a high tank and a chain. The lid lifts.

var _chain: Node3D
var _left := 0.0


func _ready() -> void:
	remember()
	var lid := pivot(Vector3(0, 0.425, -0.17))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.188, 0.01), Vector2(0.18, 0.022), Vector2(0.0, 0.026)]), Blocks.material("pent_walnut"), 28, Vector2(1.0, 1.2)), Vector3(0, 0, 0.205), lid)
	rounded(Vector3(0.2, 0.012, 0.02), 0.004, Vector3(0, 0.012, 0.0), "pent_brass", lid)
	merge_parts(lid)
	var one := Moving.new()
	one.node = lid
	one.property = ^"rotation:x"
	one.open_at = -1.72
	one.title = "the lid"
	one.open_sound = S + "piece_up"
	one.shut_sound = S + "drawer_close"
	one.handle = handle("", Vector3(0.4, 0.07, 0.12), Vector3(0, 0.015, 0.36), func(_player: Player) -> void: move(one, not one.is_open), lid)
	one.changed = func(now: bool, _instant: bool) -> void:
		var seat := get_node_or_null(^"Seat1") as Seat
		if seat != null:
			seat.enabled = not now
	moving.append(one)
	move(one, false, true)
	_chain = pivot(Vector3(0.24, 2.0, -0.1))
	tube([Vector3.ZERO, Vector3(0, -0.7, 0)], 0.003, "pent_brass", _chain)
	lathe([Vector2(0, -0.82), Vector2(0.017, -0.81), Vector2(0.012, -0.76), Vector2(0.018, -0.72), Vector2(0.004, -0.7)], Vector3.ZERO, "#e6dcc4 r0.3", _chain)
	merge_parts(_chain)
	handle("Pull the chain", Vector3(0.12, 0.4, 0.12), Vector3(0.24, 1.3, -0.1), func(_player: Player) -> void:
		var tug := create_tween()
		tug.tween_property(_chain, "position:y", 1.93, 0.15)
		tug.tween_property(_chain, "position:y", 2.0, 0.35)
		if _left > Time.get_ticks_msec():
			sound("click", Vector3(0.2, 2, 0), -12.0, 0.7)
			return
		_left = Time.get_ticks_msec() + 5200
		sound(S + "flush", Vector3(0, 0.8, 0), -3.0))
