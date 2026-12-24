extends Prop
## Mr. Marchbanks's desk, with his diary, his taffy and his favorite stamp.

var _drawers: Array[PierStoryDrawer] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var drawer := PierStoryDrawer.add(self, Vector3(0.485, 0.53 - 0.2 * i, -0.33), Vector3(0.39, 0.18, 0.5), PI)
		drawer.moved.connect(_reach.bind(drawer))
		_drawers.append(drawer)
	var diary := Document.new()
	diary.name = "Diary"
	diary.text = "pier_story/diary"
	diary.position = Vector3(-0.05, 0.026, -0.14)
	diary.rotation.y = 0.15
	_drawers[0].add_child(diary)
	var tin := BowlingAssembly.new()
	tin.rounded(Vector3(0.18, 0.06, 0.12), 0.012, Vector3(0, 0.032, 0), "#2f6a66 r0.4 m0.4")
	tin.text("SALT TAFFY", 0.022, Vector3(0, 0.0631, 0.0), "#e2d2aa r0.5", "deco", Vector3(-90, 0, 0))
	part(tin.build(), Vector3(0, 0.016, -0.14), _drawers[1])
	handle("Take a taffy", Vector3(0.2, 0.08, 0.14), Vector3(0, 0.05, -0.14), _taffy, _drawers[1]).name = "Taffy"
	var stamp := BowlingAssembly.new()
	stamp.box(Vector3(0.07, 0.014, 0.035), Vector3(0, 0.007, 0), "#5f4429 r0.6")
	stamp.lathe([Vector2(0.008, 0.014), Vector2(0.006, 0.03), Vector2(0.014, 0.048), Vector2(0.0, 0.06)], Vector3.ZERO, "#17130f r0.4", Vector3.ZERO, 14)
	part(stamp.build(), Vector3(0.05, 0.016, -0.14), _drawers[2])
	handle("Try the stamp", Vector3(0.12, 0.09, 0.09), Vector3(0.05, 0.05, -0.14), func(_player: Player) -> void:
		sound("pier_punch", _drawers[2].position, -8.0, 0.7)
		Captions.say(self, "It says SPRING."), _drawers[2]).name = "Stamp"
	for drawer: PierStoryDrawer in _drawers:
		_reach(false, drawer)
	PierStoryModels.fade(self, 14.0)


func capture() -> Variant:
	return _drawers.map(func(drawer: PierStoryDrawer) -> bool: return drawer.is_open)


func restore(state: Variant) -> void:
	for i: int in 3:
		_drawers[i].set_open(bool((state as Array)[i]), true)


## What is inside can only be used while the drawer is open.
func _reach(on: bool, drawer: PierStoryDrawer) -> void:
	for node: Node in drawer.get_children():
		if node is Interactable and node != drawer.handle:
			PierStoryModels.allow(node as Interactable, on)


func _taffy(player: Player) -> void:
	var held := Held.new(&"pier_taffy", "Salt taffy", Vector3(0.06, 0.02, 0.02))
	var art := BowlingAssembly.new()
	art.cylinder(0.009, 0.034, Vector3(0, 0.01, 0), "#d9a08c r0.6", Vector3(0, 0, 90), 10)
	for side: float in [-1.0, 1.0]:
		art.prism(PackedVector2Array([Vector2(0, -0.002), Vector2(side * 0.018, -0.01), Vector2(side * 0.018, 0.01), Vector2(0, 0.002)]), 0.002, Vector3(side * 0.017, 0.01, 0), "#e8dcc0 r0.7")
	var body := MeshInstance3D.new()
	body.mesh = art.build()
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.1, -0.12, -0.28))
	held.verb = "Eat"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "pier_story_squeeze", Vector3.ZERO, -16.0, 1.4)
		Captions.say(by, "Still soft. It tastes of the sea, or what somebody was told about it.")
		Hands.of(by).discard()
	Hands.of(player).take(held)
