class_name CoatHat
## Hats from the coat check. A hat is worn, so all the player sees of it is the
## brim along the top of the view.

const KINDS: Array[Dictionary] = [
	{"name": "Bowler", "paint": "#191517", "band": "#3f0d12", "brim": 0.148, "worn": "It fits. It was already the right size."},
	{"name": "Cloche", "paint": "#5a1219", "band": "#b08a4c", "brim": 0.128, "worn": "Somebody's hairpin is still in it."},
	{"name": "Top hat", "paint": "#121114", "band": "#2a2528", "brim": 0.152, "worn": "The lining says: return to row A."},
	{"name": "Fedora", "paint": "#5b4a33", "band": "#241a17", "brim": 0.16, "worn": "Rain is still dripping off it."},
	{"name": "Usher's cap", "paint": "#6b141b", "band": "#c39a52", "brim": 0.13, "worn": "You feel like showing somebody to a seat."},
]
const STRETCH := Vector2(0.86, 1.0) # Heads are longer than they are wide.


static func id(kind: int) -> StringName:
	return StringName("hat:" + String(KINDS[kind].name).to_snake_case().replace("'", "").replace(" ", "_"))


## The origin is the middle of its underside. The front is +z.
static func model(kind: int) -> Node3D:
	var root := Node3D.new()
	var about := KINDS[kind]
	var brim: float = about.brim
	var outline: Array = []
	match kind:
		0:
			outline = [[0, 0.004], [brim - 0.012, 0.0], [brim, 0.012], [brim - 0.004, 0.017], [0.106, 0.008], [0.103, 0.05], [0.094, 0.09], [0.066, 0.12], [0.03, 0.13], [0, 0.131]]
		1:
			outline = [[0, 0.004], [brim - 0.01, -0.012], [brim, -0.008], [0.108, 0.02], [0.107, 0.07], [0.094, 0.115], [0.06, 0.14], [0.02, 0.147], [0, 0.147]]
		2:
			outline = [[0, 0.004], [brim - 0.01, 0.0], [brim, 0.011], [brim - 0.004, 0.015], [0.102, 0.007], [0.097, 0.09], [0.106, 0.165], [0.104, 0.17], [0, 0.172]]
		3:
			outline = [[0, 0.004], [brim - 0.006, 0.0], [brim, 0.006], [0.107, 0.009], [0.103, 0.06], [0.09, 0.105], [0.072, 0.116], [0.04, 0.106], [0, 0.1]]
		_:
			outline = [[0, 0.002], [0.104, 0.0], [0.105, 0.004], [0.099, 0.075], [0.094, 0.08], [0, 0.082]]
	var points := PackedVector2Array()
	for point: Array in outline:
		points.append(Vector2(point[0], point[1]))
	Blocks.add_mesh(root, "Felt", Shapes.lathe(points, Blocks.material(about.paint), 44, STRETCH), Vector3.ZERO)
	var foot := 0.012 if kind != 1 else 0.026
	Blocks.add_mesh(root, "Band", Shapes.lathe(PackedVector2Array([Vector2(0.108, foot), Vector2(0.1085, foot + 0.004), Vector2(0.1065, foot + 0.026), Vector2(0.104, foot + 0.028)]), Blocks.material(about.band), 28, STRETCH), Vector3.ZERO)
	if kind == 4: # A shiny peak and two buttons.
		var peak := PackedVector2Array()
		for i: int in 13:
			var angle := lerpf(-1.25, 1.25, i / 12.0)
			peak.append(Vector2(sin(angle) * 0.098, cos(angle) * 0.152))
		peak.append(Vector2(0.07, 0.06))
		peak.append(Vector2(-0.07, 0.06))
		var visor := Blocks.add_mesh(root, "Peak", Shapes.prism(peak, 0.004, Blocks.material("#121012")), Vector3(0, 0.006, 0))
		visor.rotation.x = PI / 2.0 + 0.1
		for side: float in [-1.0, 1.0]:
			Blocks.add_mesh(root, "Button", Shapes.sphere(Vector3.ONE * 0.014, Blocks.material("#c39a52"), 8), Vector3(side * 0.075, 0.024, 0.08))
	elif kind == 1:
		for i: int in 5: # A small fan on the side.
			var leaf := Blocks.add_mesh(root, "Leaf", Blocks.box_mesh(Vector3(0.004, 0.045, 0.01), about.band), Vector3(0.094, 0.06, 0.02 + (i - 2) * 0.007))
			leaf.rotation.x = (i - 2) * 0.35
	ManagerParts.merge(root, true)
	return root


static func held(kind: int) -> Held:
	var item := Held.new(id(kind), KINDS[kind].name, Vector3(0.28, 0.13, 0.28))
	item.mass = 0.1
	item.verb = "Tip your hat"
	var worn := Transform3D(Basis.from_euler(Vector3(0.1, PI, 0)), Vector3(0, 0.082 if kind < 3 else 0.096, 0.012))
	item.pose = worn
	var hat := model(kind)
	item.add_child(hat)
	item.on_use = func(_player: Player) -> void:
		if not hat.is_inside_tree():
			return
		var tip := hat.create_tween().set_trans(Tween.TRANS_SINE)
		tip.tween_property(hat, "transform", Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, -0.03, 0.035)), 0.22)
		tip.tween_interval(0.12)
		tip.tween_property(hat, "transform", Transform3D.IDENTITY, 0.3)
	return item
