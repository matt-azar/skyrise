extends Prop
## A partner desk with seven drawers on this side, and something in each.

const PULL := 0.34
## Where each drawer is: [middle, front size]. The first is the wide one in the middle.
const FRONTS: Array[Array] = [
	[Vector3(0, 0.67, 0.472), Vector2(0.78, 0.09)],
	[Vector3(-0.72, 0.62, 0.472), Vector2(0.5, 0.15)], [Vector3(-0.72, 0.44, 0.472), Vector2(0.5, 0.17)], [Vector3(-0.72, 0.22, 0.472), Vector2(0.5, 0.23)],
	[Vector3(0.72, 0.62, 0.472), Vector2(0.5, 0.15)], [Vector3(0.72, 0.44, 0.472), Vector2(0.5, 0.17)], [Vector3(0.72, 0.22, 0.472), Vector2(0.5, 0.23)],
]
const PAPERS: Dictionary[int, String] = {0: "numbers", 1: "invitation", 4: "bill", 6: "tally"}

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = []
var _inside: Array[Array] = []


func _ready() -> void:
	remember()
	for i: int in FRONTS.size():
		var size: Vector2 = FRONTS[i][1]
		var drawer := pivot(FRONTS[i][0])
		_drawers.append(drawer)
		_open.append(false)
		_inside.append([])
		rounded(Vector3(size.x, size.y, 0.024), 0.006, Vector3.ZERO, "pent_walnut", drawer)
		box(Vector3(size.x - 0.05, 0.002, 0.002), Vector3(0, size.y / 2.0 - 0.016, 0.012), "pent_brass", drawer)
		box(Vector3(size.x - 0.05, 0.002, 0.002), Vector3(0, -size.y / 2.0 + 0.016, 0.012), "pent_brass", drawer)
		for step: int in 3: # A stepped pull.
			rounded(Vector3(0.12 - step * 0.034, 0.012, 0.014 + step * 0.006), 0.003, Vector3(0, 0.0, 0.016 + step * 0.004), "pent_brass", drawer)
		var tray := pivot(Vector3(0, -size.y / 2.0 + 0.012, -0.2), drawer)
		var lining := "#1e3a31 r0.95"
		box(Vector3(size.x - 0.04, 0.006, 0.38), Vector3.ZERO, lining, tray)
		var high := size.y - 0.045
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, high, 0.38), Vector3(side * (size.x / 2.0 - 0.02), high / 2.0, 0), "pent_walnut", tray)
		box(Vector3(size.x - 0.04, high, 0.008), Vector3(0, high / 2.0, -0.188), "pent_walnut", tray)
		tray.visible = false
		_fill(i, tray)
		var made := handle("Open the drawer", Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.006), func(_player: Player) -> void: _slide(i, not _open[i]), drawer)
		_handles.append(made)
		_slide(i, false, true)
		await FloorManager.breathe(self)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in _drawers.size():
		_slide(i, bool(state[i]), true)


func _slide(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"
	var tray := _drawers[i].get_child(_drawers[i].get_child_count() - 2) as Node3D
	for thing: Interactable in _inside[i]:
		thing.enabled = now
		thing.collision_layer = Interactable.LAYER if now else 0
	var to: float = (FRONTS[i][0] as Vector3).z + (PULL if now else 0.0)
	if instant:
		_drawers[i].position.z = to
		tray.visible = now
		return
	if now:
		tray.visible = true
	sound("penthouse_library_drawer", FRONTS[i][0], -8.0, 1.0 if now else 1.15)
	var tween := create_tween()
	tween.tween_property(_drawers[i], "position:z", to, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not now:
		tween.tween_callback(func() -> void: tray.visible = _open[i])


func _fill(i: int, tray: Node3D) -> void:
	if PAPERS.has(i):
		var paper := Document.new()
		paper.text = "penthouse_library/" + PAPERS[i]
		paper.position = Vector3(-0.1 if i > 0 else 0.12, 0.012, 0.06)
		paper.rotation.y = 0.12 - i * 0.05
		tray.add_child(paper)
		_inside[i].append(paper)
	match i:
		0:
			for n: int in 4:
				var pencil := cylinder(0.0035, 0.16, Vector3(-0.2 + n * 0.014, 0.008, 0.05 + n * 0.006), ["#8a2f22 r0.5", "#23443a r0.5", "#c9a24a r0.5", "#23443a r0.5"][n], tray)
				pencil.rotation = Vector3(PI / 2.0, 0.06 * n, 0)
			cylinder(0.026, 0.014, Vector3(-0.09, 0.01, 0.08), "#7a2a22 r0.35 m0.5", tray)
		1:
			for n: int in 6: # The rest of the invitations, all addressed to the same guest.
				box(Vector3(0.13, 0.002, 0.18), Vector3(0.11, 0.005 + n * 0.0022, 0.03), "#e6dcc0 r0.9", tray).rotation.y = 0.02 * (n % 3)
		2:
			var watch := (load("res://art/models/vintage_pocket_watch/vintage_pocket_watch.gltf") as PackedScene).instantiate() as Node3D
			watch.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.02, 0.012, 0.06))
			tray.add_child(watch)
			Blocks.light_from_probes(watch)
			_inside[i].append(handle("Wind the watch", Vector3(0.09, 0.05, 0.11), Vector3(0.02, 0.02, 0.06), func(_player: Player) -> void:
				sound("penthouse_study_tumbler", (FRONTS[2][0] as Vector3) + Vector3(0, 0, 0.3), -8.0, 1.6)
				Captions.say(self, "Fully wound. It is not that kind of stopped."), tray))
		3:
			for n: int in 9: # Bulbs, all spent.
				var at := Vector3(-0.16 + (n % 5) * 0.075, 0.034, -0.02 + floori(n / 5.0) * 0.1)
				ball(0.029, at, "#8f9696 r0.1 a0.55", tray)
				cylinder(0.013, 0.028, at + Vector3(0, 0, 0.036), "#a08a5a r0.4 m0.8", tray).rotation.x = PI / 2.0
		4:
			rounded(Vector3(0.1, 0.03, 0.07), 0.006, Vector3(0.12, 0.018, 0.06), "pent_brass", tray)
		5:
			lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.03), Vector2(0.056, 0.034)], Vector3(0.02, 0.004, 0.06), "#7a2a22 r0.35 m0.5", tray)
			for n: int in 7:
				ball(0.011, Vector3(0.02 + cos(n * 1.05) * 0.034 * float(n > 0), 0.036, 0.06 + sin(n * 1.05) * 0.034 * float(n > 0)), "#e8e0cc r0.5", tray)
			_inside[i].append(handle("Take a mint", Vector3(0.14, 0.07, 0.14), Vector3(0.02, 0.03, 0.06), _give_mint, tray))
		6:
			box(Vector3(0.16, 0.05, 0.22), Vector3(0.1, 0.03, 0.03), "#d8cdb0 r0.9", tray)


func _give_mint(player: Player) -> void:
	var mint := Held.new(&"mint", "Mint", Vector3(0.03, 0.03, 0.03))
	ball(0.012, Vector3(0, 0.012, 0), "#e8e0cc r0.5", mint)
	mint.pose = Transform3D(Basis.IDENTITY, Vector3(0.12, -0.12, -0.32))
	mint.verb = "Eat"
	mint.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.2), -12.0, 1.4)
		Captions.say(by, "Peppermint. It was somebody's favorite.")
		Hands.of(by).discard()
	Hands.of(player).take(mint)
