extends Prop
## A red roll cabinet, facing +Z. Every drawer slides out, and the wrench in the
## second one can be borrowed.

const DRAWERS: Array[Array] = [
	[0.09, "Sockets. The ten is missing."],
	[0.09, ""],
	[0.13, "Feeler gauges, fuses, a wishbone."],
	[0.13, "Points and plugs for a car nobody makes."],
	[0.2, "Rags. Clean ones underneath."],
	[0.2, "A pair of ladies' shoes, size seven, and a hard hat."],
]

var _open: Array[bool] = []
var _slides: Array[Node3D] = []


func _ready() -> void:
	const W := 0.78
	const D := 0.46
	box(Vector3(W, 0.03, D), Vector3(0, 0.99, 0), "#8f1c12 r0.35 m0.2")
	box(Vector3(W, 0.86, 0.02), Vector3(0, 0.55, -D / 2.0), "#8f1c12 r0.35 m0.2")
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.02, 0.86, D), Vector3(side * W / 2.0, 0.55, 0), "#8f1c12 r0.35 m0.2")
		for z: float in [-0.17, 0.17]:
			cylinder(0.05, 0.03, Vector3(side * 0.32, 0.05, z), "#1b1b1b r0.8").rotation.z = PI / 2.0
	box(Vector3(W, 0.03, D), Vector3(0, 0.115, 0), "#8f1c12 r0.35 m0.2")
	Blocks.add_shape(self, "Body", Vector3(W, 1.0, D), Vector3(0, 0.5, 0))
	var top := 0.965
	for i: int in DRAWERS.size():
		var tall: float = DRAWERS[i][0]
		var slide := pivot(Vector3(0, top - tall / 2.0, 0))
		top -= tall + 0.004
		_slides.append(slide)
		_open.append(false)
		box(Vector3(W - 0.05, tall, 0.015), Vector3(0, 0, D / 2.0), "#a8241a r0.3 m0.2", slide)
		box(Vector3(W - 0.12, 0.014, 0.02), Vector3(0, tall / 2.0 - 0.016, D / 2.0 + 0.014), "chrome", slide)
		box(Vector3(W - 0.06, 0.006, D - 0.05), Vector3(0, -tall / 2.0 + 0.006, 0), "#3a3a3a r0.7 m0.4", slide)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.006, tall * 0.8, D - 0.05), Vector3(side * (W / 2.0 - 0.035), -tall * 0.1, 0), "#3a3a3a r0.7 m0.4", slide)
		_fill(i, slide, tall)
		var touch := handle("Open drawer", Vector3(W - 0.06, tall - 0.01, 0.05), Vector3(0, 0, D / 2.0 + 0.02), _on_used.bind(i), slide)
		touch.name = "Touch"
	Blocks.light_from_probes(self)


func _fill(i: int, slide: Node3D, tall: float) -> void:
	var low := -tall / 2.0 + 0.012
	if i == 1:
		for k: int in 5:
			var long := 0.2 - k * 0.02
			box(Vector3(0.016, 0.006, long), Vector3(-0.24 + k * 0.06, low + 0.004, 0.02), "chrome", slide)
			cylinder(0.016, 0.008, Vector3(-0.24 + k * 0.06, low + 0.005, 0.02 - long / 2.0), "chrome", slide)
			cylinder(0.014, 0.008, Vector3(-0.24 + k * 0.06, low + 0.005, 0.02 + long / 2.0), "chrome", slide)
		handle("Take a wrench", Vector3(0.32, 0.05, 0.3), Vector3(-0.12, low + 0.03, 0), func(player: Player) -> void:
			if _open[1]:
				Hands.of(player).take(_wrench())
				sound("garage_key", Vector3.UP * 0.8, -8.0, 0.6), slide)
	elif i == 0:
		for k: int in 9:
			cylinder(0.008 + k * 0.0012, 0.03, Vector3(-0.28 + k * 0.05, low + 0.016, 0), "chrome", slide)
	elif i == 4:
		for k: int in 3:
			rounded(Vector3(0.18, 0.04, 0.2), 0.015, Vector3(-0.22 + k * 0.21, low + 0.022, 0), ["#a8402c r1", "#c9c0a8 r1", "#7a8a94 r1"][k], slide)


func _wrench() -> Held:
	var item := Held.new(&"garage_wrench", "Wrench", Vector3(0.05, 0.02, 0.24))
	item.verb = "Tap it"
	for shape: Array in [[Vector3(0.02, 0.008, 0.2), Vector3(0, 0.01, 0)], [Vector3(0.045, 0.01, 0.04), Vector3(0, 0.01, -0.11)], [Vector3(0.04, 0.01, 0.035), Vector3(0, 0.01, 0.11)]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.box_mesh(shape[0], "chrome")
		node.position = shape[1]
		item.add_child(node)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.6, 0.3, 0)), Vector3(0.22, -0.24, -0.42))
	item.on_use = func(player: Player) -> void: Sounds.play(player, "garage_key", Vector3(0, 1.3, 0), -4.0, 0.5)
	return item


func _on_used(_player: Player, i: int) -> void:
	_open[i] = not _open[i]
	sound("garage_drawer", _slides[i].position, -6.0, 1.15 if _open[i] else 0.95)
	create_tween().tween_property(_slides[i], "position:z", 0.3 if _open[i] else 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	(_slides[i].get_node(^"Touch") as Interactable).prompt = "Close drawer" if _open[i] else "Open drawer"
	if _open[i] and not String(DRAWERS[i][1]).is_empty():
		Captions.say(self, DRAWERS[i][1])
