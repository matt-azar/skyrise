extends Prop
## A tray of free spotter's cards, and the brass pin for whoever fills one.

const TAKEN := "aquarium.pin"

var _pin: Node3D
var _pin_handle: Interactable


func _ready() -> void:
	# A fan of cards. The top one is drawn, the rest are its edges.
	var stack := ShopMesh.new()
	for i: int in 9:
		stack.block(Vector3(0.17, 0.0016, 0.21), Vector3(-0.12, 0.013 + i * 0.0018, 0.0), Color("ddd3b6") if i % 2 == 0 else Color("efe8d2"), Vector3(0, 0.02 * sin(i * 2.3), 0))
	part(stack.commit(ShopMesh.finish(0.8)), Vector3.ZERO)
	var top := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.168, 0.208)
	var paper := ShopPrint.paper(0.15)
	quad.material = paper
	top.mesh = quad
	top.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	top.position = Vector3(-0.12, 0.0305, 0.0)
	top.rotation = Vector3(-PI / 2.0, 0.03, 0)
	add_child(top)
	ShopPrint.onto(paper, ShopPrint.page(Vector2(510, 630), Color("efe8d2"), _draw_cover), self)
	handle("Take a spotter's card", Vector3(0.2, 0.08, 0.24), Vector3(-0.12, 0.04, 0), func(player: Player) -> void:
		sound("page", Vector3.ZERO, -8.0, 1.1)
		Hands.of(player).take(SpotterCard.new())
		Captions.say(self, "Look at an animal and press F."))
	_pin = pivot(Vector3(0.09, 0.021, 0.0))
	_pin.add_child(make_pin())
	_pin_handle = handle("", Vector3(0.14, 0.07, 0.14), Vector3(0.09, 0.04, 0), _on_pin)


static func make_pin() -> MeshInstance3D:
	var mesh := ShopMesh.new()
	mesh.turned([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.026, 0.002), Vector2(0.026, 0.004), Vector2(0.023, 0.0042), Vector2(0.022, 0.003), Vector2(0, 0.003)], Vector3.ZERO, Color("c8924a"), 28)
	mesh.ball(Vector3(0.014, 0.008, 0.018), Vector3(0, 0.005, -0.006), Color("e0b468"), Vector3.ZERO, 12)
	for i: int in 8:
		var turn := lerpf(-1.9, 1.9, i / 7.0)
		var way := Vector3(sin(turn), 0, cos(turn))
		var path: Array[Vector3] = [Vector3(0, 0.005, 0.0) + way * 0.003, Vector3(0, 0.0055, 0.002) + way * 0.009, Vector3(0, 0.004, 0.002) + way * 0.015 + Vector3(way.z, 0, -way.x) * 0.002, Vector3(0, 0.004, 0.0) + way * 0.017 + Vector3(way.z, 0, -way.x) * 0.006]
		mesh.limb(path, [Vector2.ONE * 0.0024, Vector2.ONE * 0.0019, Vector2.ONE * 0.0013, Vector2.ONE * 0.0006] as Array[Vector2], Color("e0b468"), 6)
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit(ShopMesh.finish(0.25, 1.0))
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 15 != 0:
		return
	var taken := Facts.has(TAKEN)
	_pin.visible = not taken
	_pin_handle.enabled = not taken
	_pin_handle.prompt = "Take your pin" if SpotterCard.is_full() else "Look at the brass pin"


func _on_pin(player: Player) -> void:
	if not SpotterCard.is_full():
		Captions.say(self, "The pin is for a full card. You have %d still to find." % (24 - SpotterCard.count()))
		return
	Facts.put(TAKEN)
	_pin.hide()
	sound("aquarium_token", Vector3.ZERO, -8.0)
	var pin := Held.new(&"spotter_pin", "Spotter's pin", Vector3(0.055, 0.01, 0.055))
	pin.add_child(make_pin())
	pin.pose = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0.09, -0.1, -0.24))
	pin.verb = "Pin it on"
	pin.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "click", Vector3(0, -0.2, -0.2), -10.0, 1.4)
		Hands.of(by).discard()
		Facts.put("aquarium.pin_worn")
		Captions.say(self, "The pin is on your collar.")
	Hands.of(player).take(pin)


func _draw_cover(on: Control) -> void:
	var ink := SeaPictures.INK
	on.draw_rect(Rect2(18, 18, 474, 594), ink, false, 5.0)
	ShopPrint.write(on, "SPOTTER'S CARD", Vector2(255, 44), 52, ink, "deco", true)
	SeaPictures.draw(on, "octopus", Rect2(105, 130, 300, 300), ink)
	ShopPrint.write(on, "24 animals. Take one, it is free.", Vector2(255, 470), 34, ink, "sign", true, 400)
