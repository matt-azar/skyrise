extends Prop
## A cuckoo clock. Pull the chain. Some of the time the bird is out.

var pulls := 0

var _doors: Array[Node3D] = []
var _bird: Node3D
var _chain: Node3D
var _busy := false


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.05, 0.42, 0.105))
		box(Vector3(0.05, 0.09, 0.008), Vector3(-side * 0.025, 0, 0), "#1f8a86 r0.5", hinge)
		_doors.append(hinge)
	_bird = pivot(Vector3(0, 0.4, 0.02))
	part(Shapes.sphere(Vector3(0.035, 0.035, 0.055), Blocks.material("#f0b040 r0.4")), Vector3.ZERO, _bird)
	ball(0.014, Vector3(0, 0.018, 0.024), "#f0b040 r0.4", _bird)
	box(Vector3(0.006, 0.006, 0.02), Vector3(0, 0.016, 0.043), "#c03a2c r0.4", _bird)
	_bird.visible = false
	_chain = pivot(Vector3(0.07, -0.1, 0.06))
	cylinder(0.003, 0.5, Vector3(0, -0.25, 0), "brass", _chain)
	lathe([Vector2(0, 0), Vector2(0.014, 0.012), Vector2(0.02, 0.05), Vector2(0.01, 0.1), Vector2(0, 0.105)], Vector3(0, -0.6, 0), "#5a3a24 r0.6", _chain)
	handle("Pull the chain", Vector3(0.16, 0.6, 0.14), Vector3(0.07, -0.4, 0.08), func(_player: Player) -> void: call_out(3))
	FloorManager.when_complete(func() -> void:
		for shop: Node in get_tree().get_nodes_in_group(&"mall_clocks"):
			shop.connect(&"struck", call_out))


func call_out(times: int) -> void:
	if _busy:
		return
	_busy = true
	pulls += 1
	var home := pulls % 4 != 0
	create_tween().tween_property(_chain, "position:y", -0.16, 0.15)
	_swing(1.9)
	_bird.visible = home
	if home:
		for i: int in mini(times, 12):
			var tween := create_tween()
			tween.tween_property(_bird, "position:z", 0.17, 0.12)
			tween.tween_interval(0.5)
			tween.tween_property(_bird, "position:z", 0.02, 0.15)
			sound("mall_cuckoo", Vector3(0, 0.4, 0.1), -4.0)
			await get_tree().create_timer(1.15, false).timeout
	else:
		await get_tree().create_timer(1.6, false).timeout
		Captions.say(self, "The bird is out.")
		await get_tree().create_timer(1.0, false).timeout
	_swing(0.0)
	create_tween().tween_property(_chain, "position:y", -0.1, 0.6)
	await get_tree().create_timer(0.4, false).timeout
	_bird.visible = false
	_busy = false


func _swing(angle: float) -> void:
	for i: int in 2:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_doors[i], "rotation:y", angle * (-1.0 if i == 0 else 1.0), 0.2)
	sound("mall_latch", Vector3(0, 0.4, 0.1), -14.0, 1.4)
