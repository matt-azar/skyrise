class_name RestLarderChest
extends Prop
## The oak ice chest: a tall door to the ice and two smaller ones. Each has a heavy
## nickel latch. Cold air always finds its way out under the tall one.

const GROUP := &"rest_larder_chest"
## Width, height, middle, and whether it is hinged on the right.
const DOORS: Array[Array] = [["the ice door", Vector2(0.86, 1.5), Vector3(-0.47, 0.98, 0.35), false], ["the upper door", Vector2(0.8, 0.7), Vector3(0.47, 1.38, 0.35), true], ["the lower door", Vector2(0.8, 0.7), Vector3(0.47, 0.58, 0.35), true]]

var open: Array[bool] = [false, false, false]
var eaten := false
var seen_plate := false

var _hinges: Array[Node3D] = []
var _latches: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _mist: ShaderMaterial
var _supper: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for i: int in DOORS.size():
		_build_door(i)
	_mist = ShaderMaterial.new()
	_mist.shader = preload("res://game/props/restaurant/larder/mist.gdshader")
	for i: int in 3: # Three thin sheets, one over another.
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(1.5 - i * 0.2, 1.5 - i * 0.35)
		sheet.material = _mist
		var node := part(sheet, Vector3(-0.47, 0.02 + i * 0.035, 0.36 + sheet.size.y / 2.0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_supper = pivot(Vector3(0.4, 0.27, 0.08))
	handle("Look at the plate", Vector3(0.3, 0.14, 0.24), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		seen_plate = true
		Captions.say(self, "A clean plate. It was a sandwich." if eaten else "A ham sandwich. The label says: M. Personne. Please do not touch."), _supper)
	_show(true)
	Blocks.light_from_probes(self)


func _build_door(i: int) -> void:
	var size: Vector2 = DOORS[i][1]
	var side := 1.0 if DOORS[i][3] else -1.0
	var hinge := pivot((DOORS[i][2] as Vector3) + Vector3(side * size.x / 2.0, 0, 0))
	var middle := Vector3(-side * size.x / 2.0, 0, 0)
	rounded(Vector3(size.x, size.y, 0.07), 0.012, middle, "rest_wood_loose", hinge)
	box(Vector3(size.x - 0.06, size.y - 0.06, 0.012), middle + Vector3(0, 0, -0.04), "#8f9698 r0.36 m0.8", hinge)
	# A raised panel with a stem climbing round it.
	rounded(Vector3(size.x - 0.2, size.y - 0.2, 0.02), 0.008, middle + Vector3(0, 0, 0.036), "rest_wood_loose", hinge)
	var w := size.x / 2.0 - 0.07
	var h := size.y / 2.0 - 0.07
	for way: float in [-1.0, 1.0]:
		tube(_curve([Vector3(way * w, -h, 0.04), Vector3(way * w * 1.02, 0, 0.042), Vector3(way * w * 0.86, h * 0.8, 0.044), Vector3(way * w * 0.4, h, 0.044), Vector3(way * w * 0.16, h * 0.8, 0.046), Vector3(way * w * 0.3, h * 0.66, 0.046)], middle), 0.009, "#c9c8c2 r0.22 m0.95", hinge)
	for way: float in [-0.36, 0.36]: # Strap hinges.
		rounded(Vector3(0.17, 0.045, 0.012), 0.005, Vector3(-side * 0.075, size.y * way, 0.043), "#c9c8c2 r0.22 m0.95", hinge)
		cylinder(0.014, 0.075, Vector3(0, size.y * way, 0.043), "#c9c8c2 r0.22 m0.95", hinge)
	var latch := pivot(Vector3(-side * (size.x - 0.07), 0, 0.045), hinge)
	rounded(Vector3(0.075, 0.12, 0.014), 0.006, Vector3.ZERO, "#c9c8c2 r0.22 m0.95", latch)
	var arm := pivot(Vector3(0, 0, 0.018), latch)
	rounded(Vector3(0.19, 0.03, 0.02), 0.009, Vector3(side * 0.06, 0, 0), "#c9c8c2 r0.22 m0.95", arm)
	ball(0.02, Vector3(side * 0.15, 0, 0.004), "#c9c8c2 r0.22 m0.95", arm)
	_hinges.append(hinge)
	_latches.append(arm)
	_handles.append(handle("", Vector3(size.x, size.y, 0.1), middle, func(_player: Player) -> void: swing(i, not open[i]), hinge))


func _curve(points: Array[Vector3], by: Vector3) -> Array[Vector3]:
	var curve := Curve3D.new()
	for i: int in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i] + by, -along, along)
	var made: Array[Vector3] = []
	for i: int in 22:
		made.append(curve.samplef(i / 21.0 * (points.size() - 1)))
	return made


func swing(i: int, now: bool) -> void:
	open[i] = now
	sound("restaurant_larder_latch", DOORS[i][2], -4.0)
	var side := 1.0 if DOORS[i][3] else -1.0
	var tween := create_tween()
	if now:
		tween.tween_property(_latches[i], "rotation:z", side * 0.7, 0.14)
	tween.tween_property(_hinges[i], "rotation:y", side * 1.75 if now else 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	if not now:
		tween.tween_property(_latches[i], "rotation:z", 0.0, 0.12)
		tween.tween_callback(func() -> void: sound("restaurant_larder_thud", DOORS[i][2], -8.0))
	else:
		sound("restaurant_larder_draft", DOORS[i][2], -10.0)
	if i == 2 and not now and seen_plate and not eaten:
		_eat_it()
	_show()


## Shut the door on a sandwich for M. Personne, and somebody has it.
func _eat_it() -> void:
	await get_tree().create_timer(1.2, false).timeout
	if not open[2] and not eaten:
		eaten = true
		sound("bite", DOORS[2][2], -22.0, 0.7)
		_show()


func _show(instant := false) -> void:
	for i: int in 3:
		_handles[i].prompt = ("Close " if open[i] else "Open ") + String(DOORS[i][0])
		if instant:
			var side := 1.0 if DOORS[i][3] else -1.0
			_hinges[i].rotation.y = side * 1.75 if open[i] else 0.0
			_latches[i].rotation.z = side * 0.7 if open[i] else 0.0
	_mist.set_shader_parameter(&"strength", 0.75 if open[0] else 0.42)
	for old: Node in _supper.get_children():
		if old is MeshInstance3D:
			old.queue_free()
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.115, 0.014), Vector2(0.113, 0.016), Vector2(0.07, 0.005), Vector2(0, 0.004)], Vector3.ZERO, "#efeadd r0.22", _supper)
	if not eaten:
		for i: int in 3:
			rounded(Vector3(0.13, [0.018, 0.012, 0.018][i], 0.1), 0.005, Vector3(0, [0.014, 0.029, 0.043][i], 0), ["#d9b47c r0.85", "#d2828a r0.5", "#cfa468 r0.85"][i], _supper)
	box(Vector3(0.09, 0.05, 0.002), Vector3(0.0, 0.028, 0.121), "#efe6cf r0.8", _supper).rotation.x = -0.3


func capture() -> Dictionary:
	return {"open": open.duplicate(), "eaten": eaten}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("open", [])
	for i: int in 3:
		open[i] = bool(saved[i]) if i < saved.size() else false
	eaten = bool(state.get("eaten", false))
	_show(true)
