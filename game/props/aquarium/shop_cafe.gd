extends Prop
## The cafe's counter: an urn with three taps, a stack of cups, croissants under
## glass and a card saying what there is.

const TAPS: Array[Array] = [["tea", -0.62], ["coffee", -0.5], ["cocoa", -0.38]]
const URN := Vector3(-0.5, 1.03, -0.06)

var _pouring := false
var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D


func _ready() -> void:
	_build_urn()
	var cups := MultiMesh.new()
	cups.transform_format = MultiMesh.TRANSFORM_3D
	cups.mesh = ShopCup.china_mesh()
	cups.instance_count = 11
	for i: int in 11:
		cups.set_instance_transform(i, ShopKit.place(Vector3(0.02 + (i / 4) * 0.1, 1.051 + (i % 4) * 0.043, -0.03 + 0.05 * ((i / 4) % 2)), Vector3(0, i * 1.7, 0)))
	var stack := MultiMeshInstance3D.new()
	stack.multimesh = cups
	stack.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(stack)
	handle("Take a cup", Vector3(0.36, 0.26, 0.24), Vector3(0.11, 1.17, 0), func(player: Player) -> void:
		sound("ice_drop", Vector3(0.1, 1.1, 0), -24.0, 0.6)
		Hands.of(player).take(ShopCup.new()))
	var dome := part(Shapes.lathe(PackedVector2Array([Vector2(0.145, 0), Vector2(0.145, 0.07), Vector2(0.12, 0.125), Vector2(0.06, 0.16), Vector2(0, 0.168)]), Blocks.material("#e6f4ee r0.03 a0.13"), 28), Vector3(0.95, 1.15, 0.02))
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lathe([Vector2(0.008, 0), Vector2(0.006, 0.01), Vector2(0.014, 0.022), Vector2(0, 0.034)], Vector3(0.95, 1.315, 0.02), "aq_brass")
	handle("Take a croissant", Vector3(0.32, 0.32, 0.32), Vector3(0.95, 1.2, 0.02), _take_croissant)
	PictureDocument.place(self, ShopKit.SHOP + "menu", ShopKit.place(Vector3(0.5, 1.165, 0.12), Vector3(-0.16, 0, 0)), true)
	var stand := ShopMesh.new()
	stand.block(Vector3(0.17, 0.012, 0.07), Vector3(0.5, 1.057, 0.13), Color("4a2e1c"))
	stand.block(Vector3(0.168, 0.228, 0.006), Vector3(0.5, 1.1645, 0.1155), Color("4a2e1c"), Vector3(-0.16, 0, 0))
	part(stand.commit(ShopMesh.finish(0.5)), Vector3.ZERO)


func _build_urn() -> void:
	var mesh := ShopMesh.new()
	var brass := Color("c8924a")
	mesh.turned([Vector2(0.17, 0), Vector2(0.17, 0.02), Vector2(0.12, 0.05), Vector2(0.1, 0.1), Vector2(0.16, 0.14), Vector2(0.185, 0.22), Vector2(0.185, 0.46), Vector2(0.16, 0.53), Vector2(0.17, 0.54), Vector2(0.17, 0.555), Vector2(0.1, 0.61), Vector2(0.03, 0.64), Vector2(0.012, 0.655), Vector2(0.026, 0.68), Vector2(0, 0.7)], URN, brass, 36)
	for y: float in [0.23, 0.45]:
		mesh.turned([Vector2(0.186, 0), Vector2(0.192, 0.006), Vector2(0.186, 0.012)], URN + Vector3(0, y, 0), Color("e0b468"), 36)
	for side: float in [-1.0, 1.0]:
		mesh.rod([URN + Vector3(side * 0.18, 0.42, 0), URN + Vector3(side * 0.23, 0.43, 0), URN + Vector3(side * 0.24, 0.36, 0), URN + Vector3(side * 0.18, 0.33, 0)], 0.009, brass, 8)
	mesh.rod([URN + Vector3(-0.14, 0.17, 0.13), URN + Vector3(0, 0.17, 0.19), URN + Vector3(0.14, 0.17, 0.13)], 0.012, brass, 8)
	for tap: Array in TAPS:
		var x := float(tap[1])
		mesh.rod([Vector3(x, 1.2, 0.08), Vector3(x, 1.2, 0.17), Vector3(x, 1.165, 0.178)], 0.01, brass, 8)
		mesh.rod([Vector3(x, 1.2, 0.14), Vector3(x, 1.245, 0.14)], 0.005, brass, 6)
	part(mesh.commit(ShopMesh.finish(0.22, 1.0)), Vector3.ZERO)
	var knobs := ShopMesh.new()
	for tap: Array in TAPS:
		knobs.ball(Vector3(0.05, 0.018, 0.018), Vector3(float(tap[1]), 1.25, 0.14), Color("efe8d2"), Vector3.ZERO, 10)
		handle("Fill a cup with " + tap[0], Vector3(0.115, 0.26, 0.14), Vector3(float(tap[1]), 1.18, 0.17), _pour.bind(tap[0], float(tap[1])))
	knobs.block(Vector3(0.4, 0.008, 0.12), Vector3(-0.5, 1.034, 0.18), Color("2a2622")) # Drip tray.
	part(knobs.commit(ShopMesh.finish(0.3)), Vector3.ZERO)
	for tap: Array in TAPS:
		words(String(tap[0]).to_upper(), 0.017, Vector3(float(tap[1]), 1.285, 0.142), Color("3a2410"), "bold")
	_stream = cylinder(0.0035, 0.09, Vector3(0, 1.12, 0.178), "#4a2412 r0.1")
	_stream.hide()
	_hiss = loop("loop_soda", URN + Vector3(0, 0.2, 0.2), -16.0, 8.0)
	var haze := ShopCup.steam(0.12, 0.2)
	haze.position = URN + Vector3(0.06, 0.62, 0)
	add_child(haze)


func _pour(player: Player, drink: String, x: float) -> void:
	if _pouring:
		return
	_pouring = true
	var hands := Hands.of(player)
	var cup := hands.item as ShopCup
	if cup == null:
		cup = ShopCup.new()
	else:
		hands.give()
	var spot := pivot(Vector3(x, 1.039, 0.178))
	spot.add_child(cup)
	cup.transform = Transform3D.IDENTITY
	Blocks.light_from_probes(cup)
	_stream.position.x = x
	(_stream.mesh as CylinderMesh).material = Blocks.material("#%s r0.1" % ShopCup.DRINKS[drink][1])
	_stream.show()
	_hiss.play()
	cup.data["drink"] = drink
	var fill := create_tween()
	fill.tween_method(func(level: float) -> void: cup.data["water"] = level, maxf(float(cup.data.water), 0.02), 1.0, 1.5)
	await fill.finished
	_hiss.stop()
	_stream.hide()
	cup.fill(drink)
	spot.remove_child(cup)
	spot.queue_free()
	_pouring = false
	hands.take(cup)


func _take_croissant(player: Player) -> void:
	var held := Held.new(&"croissant", "Croissant", Vector3(0.16, 0.05, 0.07))
	var model := (load("res://art/models/croissant/croissant.gltf") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 0.75
	held.add_child(model)
	held.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.14, -0.18, -0.36))
	held.verb = "Bite"
	held.data = {"bites": 0}
	held.on_use = func(by: Player) -> void:
		held.data.bites = int(held.data.bites) + 1
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -8.0, 1.1)
		if int(held.data.bites) == 1:
			Captions.say(self, "Still warm. Nobody baked it.")
		if int(held.data.bites) >= 4:
			Hands.of(by).discard()
			return
		model.scale.x *= 0.68
	Hands.of(player).take(held)
