extends Prop
## The table, and the box of sawdust under it, which slides out to be raked.

const RAKED := ["You rake it smooth.", "Something glints: a collar button, 1890s.", "A peppermint. It has been there longer than the building.", "Only sawdust. It smells of a carpenter's shop."]

var is_out := false
var rakes := 0

var _box: Node3D
var _push: Interactable
var _rake: Interactable
var _lines: Node3D


func _ready() -> void:
	remember()
	_box = pivot(Vector3(-0.15, 0.0, 0.0))
	box(Vector3(0.9, 0.02, 0.42), Vector3(0, 0.02, 0), "#7a5a3c r0.8", _box)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.9, 0.15, 0.02), Vector3(0, 0.085, side * 0.21), "#7a5a3c r0.8", _box)
		box(Vector3(0.02, 0.15, 0.42), Vector3(side * 0.45, 0.085, 0), "#7a5a3c r0.8", _box)
	box(Vector3(0.87, 0.06, 0.4), Vector3(0, 0.085, 0), "#c9a878 r1", _box)
	_lines = pivot(Vector3(0, 0.117, 0), _box)
	for i: int in 9:
		tube([Vector3(-0.41, 0, 0), Vector3(-0.15, 0.002, 0.008 * sin(i)), Vector3(0.15, 0, -0.008), Vector3(0.41, 0, 0)] as Array[Vector3], 0.007, "#b8966a r1", _lines).position.z = (i - 4) * 0.043
	var rake := pivot(Vector3(0.24, 0.13, 0.1), _box)
	rounded(Vector3(0.3, 0.018, 0.02), 0.006, Vector3.ZERO, "#5a4028 r0.7", rake)
	rounded(Vector3(0.018, 0.018, 0.14), 0.006, Vector3(-0.15, 0, 0), "#5a4028 r0.7", rake)
	rake.rotation.y = 0.4
	_push = handle("", Vector3(0.95, 0.18, 0.1), Vector3(0, 0.09, 0.24), func(_by: Player) -> void: _slide(not is_out), _box)
	_rake = handle("Rake the sawdust", Vector3(0.8, 0.1, 0.36), Vector3(0, 0.16, -0.02), func(_by: Player) -> void:
		sound("hospital_theater_rustle", _box.position, -12.0, 0.7)
		Captions.say(self, RAKED[rakes % RAKED.size()])
		rakes += 1
		create_tween().tween_property(_lines, ^"position:x", 0.012 * (1 if rakes % 2 else -1), 0.8).set_trans(Tween.TRANS_SINE), _box)
	_slide(false, true)


func _slide(now: bool, instant := false) -> void:
	is_out = now
	_push.prompt = "Push back the sawdust box" if now else "Pull out the sawdust box"
	_rake.collision_layer = Interactable.LAYER if now else 0
	var to := 0.42 if now else 0.0
	if instant:
		_box.position.z = to
		return
	sound("hospital_theater_scrape", _box.position, -10.0)
	create_tween().tween_property(_box, ^"position:z", to, 0.7).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return {"out": is_out, "rakes": rakes}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	rakes = int(saved.get("rakes", 0))
	_slide(bool(saved.get("out", false)), true)
