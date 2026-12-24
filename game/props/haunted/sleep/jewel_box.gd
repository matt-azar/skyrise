extends HauntedSleep
## A jewel box that plays nothing, with a locket in it.

const LOCKET: Array[String] = ["On the left, a young woman in black. On the right, a little oval mirror.", "The young woman looks older than she did a moment ago.", "The mirror side is fogged, from the inside."]

var _lid: Moving
var _looks := 0
var _leaves: Node3D


func _ready() -> void:
	remember()
	var body := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.2, 0.07, 0.008), Vector3(0, 0.042, side * 0.062), "haunted_wood", body)
		box(Vector3(0.008, 0.07, 0.116), Vector3(side * 0.096, 0.042, 0), "haunted_wood", body)
		for end: float in [-1.0, 1.0]:
			ball(0.009, Vector3(side * 0.088, 0.008, end * 0.054), "haunted_brass", body)
	rounded(Vector3(0.184, 0.03, 0.116), 0.008, Vector3(0, 0.026, 0), "haunted_velvet_plum", body)
	for i: int in 15:
		ball(0.0042, Vector3(-0.055 + cos(i * TAU / 15.0) * 0.026, 0.045, sin(i * TAU / 15.0) * 0.034), "#1c1418 r0.12", body) # Jet, not pearls.
	lathe([Vector2(0.006, 0), Vector2(0.0085, 0.0015), Vector2(0.006, 0.003)] as Array[Vector2], Vector3(-0.052, 0.043, 0.0), "haunted_silver", body)
	fuse(body)
	_leaves = pivot(Vector3(0.04, 0.044, 0.004))
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3.ZERO, _leaves)
		part(HauntedShapes.sphere(Vector3(0.03, 0.007, 0.038), Blocks.material("haunted_brass"), 16), Vector3(side * 0.0, 0.003, 0), leaf)
		part(HauntedShapes.sphere(Vector3(0.022, 0.003, 0.03), Blocks.material("#d8cbb0 r0.6" if side < 0.0 else "#aab4b8 r0.08 m1"), 12), Vector3(0, 0.0068, 0), leaf)
		leaf.name = "Left" if side < 0.0 else "Right"
	tube([Vector3(0, 0.002, -0.02), Vector3(0.03, 0.001, -0.035), Vector3(0.04, 0.001, 0.01), Vector3(0.02, 0.001, 0.04)] as Array[Vector3], 0.0012, "haunted_brass", _leaves)
	var hinge := pivot(Vector3(0, 0.078, -0.064))
	rounded(Vector3(0.204, 0.022, 0.132), 0.008, Vector3(0, 0.01, 0.064), "haunted_wood", hinge)
	box(Vector3(0.18, 0.002, 0.108), Vector3(0, -0.0015, 0.064), "haunted_velvet_plum", hinge)
	part(HauntedShapes.sphere(Vector3(0.05, 0.008, 0.03), Blocks.material("haunted_brass"), 12), Vector3(0, 0.021, 0.064), hinge)
	_lid = Moving.new()
	_lid.node = hinge
	_lid.property = ^"rotation:x"
	_lid.open_at = -1.75
	_lid.title = "the jewel box"
	_lid.open_sound = "clink"
	_lid.shut_sound = "click"
	_lid.handle = handle("", Vector3(0.21, 0.05, 0.14), Vector3(0, 0.005, 0.064), func(_player: Player) -> void: move(_lid, not _lid.is_open), hinge)
	moving.append(_lid)
	var locket := handle("Open the locket", Vector3(0.09, 0.05, 0.1), Vector3(0.045, 0.06, 0), _open_locket)
	_lid.changed = func(now: bool, _instant: bool) -> void: allow(locket, now)
	move(_lid, false, true)


func _open_locket(_player: Player) -> void:
	sound("click", Vector3(0.04, 0.05, 0), -14.0, 1.6)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_leaves, "position:y", 0.09, 0.25)
	tween.parallel().tween_property(_leaves, "rotation:x", 0.7, 0.25)
	tween.parallel().tween_property(_leaves.get_node(^"Left"), "position:x", -0.031, 0.35)
	tween.tween_interval(3.0)
	tween.tween_property(_leaves.get_node(^"Left"), "position:x", 0.0, 0.3)
	tween.tween_property(_leaves, "position:y", 0.044, 0.3)
	tween.parallel().tween_property(_leaves, "rotation:x", 0.0, 0.3)
	say_next(LOCKET, _looks)
	_looks += 1
