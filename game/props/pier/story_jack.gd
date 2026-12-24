extends Prop
## A jack-in-the-box. Turn the crank and it plays its tune. Nobody knows quite
## when he comes out, and he goes back with a push.

const BOX := 0.15

var is_out := false

var _crank: Node3D
var _lid: Node3D
var _jack: Node3D
var _spring: MeshInstance3D
var _handle: Interactable
var _turns := 0
var _due := 2
var _busy := false


func _ready() -> void:
	var art := BowlingAssembly.new()
	for side: int in 4: # Painted tin panels, each its own color
		var way := Basis(Vector3.UP, side * PI / 2.0)
		art.box(Vector3(BOX, BOX, 0.004), way * Vector3(0, BOX / 2.0, BOX / 2.0), ["#4b7f79 r0.55 m0.2", "#a8503f r0.55 m0.2"][side % 2], Vector3(0, side * 90.0, 0))
		art.box(Vector3(BOX - 0.03, BOX - 0.03, 0.001), way * Vector3(0, BOX / 2.0, BOX / 2.0 + 0.0024), "#cfc0a0 r0.6", Vector3(0, side * 90.0, 0))
		art.text(["*", "?", "!", "?"][side], 0.11, way * Vector3(0, BOX / 2.0 - 0.004, BOX / 2.0 + 0.0034), "#a8503f r0.6" if side % 2 == 0 else "#2a3752 r0.6", "round", Vector3(0, side * 90.0, 0))
	art.box(Vector3(BOX + 0.01, 0.008, BOX + 0.01), Vector3(0, 0.004, 0), "#c9a05a r0.5 m0.4")
	art.box(Vector3(BOX - 0.01, 0.003, BOX - 0.01), Vector3(0, 0.012, 0), "#17130f r0.9")
	part(art.build(), Vector3.ZERO)
	_lid = pivot(Vector3(0, BOX, -BOX / 2.0))
	box(Vector3(BOX + 0.008, 0.006, BOX + 0.008), Vector3(0, 0.003, BOX / 2.0), "#a8503f r0.55 m0.2", _lid)
	_crank = pivot(Vector3(BOX / 2.0 + 0.004, BOX * 0.5, 0))
	var arm := BowlingAssembly.new()
	arm.cylinder(0.004, 0.024, Vector3(0.012, 0, 0), "#8c8d88 r0.4 m0.8", Vector3(0, 0, 90), 8)
	arm.box(Vector3(0.005, 0.05, 0.008), Vector3(0.024, 0.022, 0), "#8c8d88 r0.4 m0.8")
	arm.ball(Vector3(0.026, 0.018, 0.018), Vector3(0.038, 0.044, 0), "#c9a05a r0.5")
	part(arm.build(), Vector3.ZERO, _crank)
	_jack = pivot(Vector3(0, 0.05, 0))
	PierStoryModels.add(self, "jack", Vector3.ZERO, _jack)
	var coil: Array[Vector3] = []
	for i: int in 61:
		coil.append(Vector3(cos(i * TAU / 10.0) * 0.034, i / 60.0, sin(i * TAU / 10.0) * 0.034))
	_spring = tube(coil, 0.0035, "#8c8d88 r0.4 m0.8")
	_spring.position.y = 0.012
	_handle = handle("Turn the crank", Vector3(0.24, 0.17, 0.2), Vector3(0.02, 0.09, 0), _use)
	_pose(0.0)
	PierStoryModels.fade(self, 13.0)


## 0 is folded in the box, 1 is out as far as the spring goes.
func _pose(out: float) -> void:
	_jack.position.y = lerpf(0.016, 0.27, out)
	_jack.scale = Vector3.ONE * lerpf(0.6, 1.0, clampf(out * 3.0, 0.0, 1.0))
	_jack.visible = out > 0.02
	_spring.visible = out > 0.02
	_spring.scale.y = maxf(_jack.position.y - 0.01, 0.01)


func _use(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	if is_out:
		sound("pier_story_lid", Vector3.UP * BOX, -8.0)
		var down := create_tween()
		down.tween_method(_pose, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_SINE)
		down.tween_property(_lid, "rotation:x", 0.0, 0.16)
		await down.finished
		is_out = false
		_turns = 0
		_due = randi_range(1, 3)
		_handle.prompt = "Turn the crank"
	else:
		_turns += 1
		var stops := randi_range(6, 11) if _turns >= _due else 12
		for i: int in stops:
			sound("pier_story_jack_%d" % i, Vector3.UP * 0.1, -9.0)
			var turn := create_tween()
			turn.tween_property(_crank, "rotation:x", _crank.rotation.x + TAU / 12.0, 0.2)
			await turn.finished
		if stops < 12:
			await _pop()
	_busy = false


func _pop() -> void:
	is_out = true
	_handle.prompt = "Push him back in"
	sound("pier_story_jack_pop", Vector3.UP * 0.2, -1.0)
	fact("pier_jack")
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.09)
	var up := create_tween()
	up.tween_method(_pose, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var sway := create_tween()
	for i: int in 7:
		sway.tween_property(_jack, "rotation:z", 0.42 * (1 - i % 2 * 2) * pow(0.72, i), 0.17).set_trans(Tween.TRANS_SINE)
	sway.tween_property(_jack, "rotation:z", 0.0, 0.15)
	await up.finished
