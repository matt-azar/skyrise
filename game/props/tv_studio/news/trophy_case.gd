extends Prop
## The station's awards, behind a sliding glass front. Each can be taken out.

const AWARDS: Array[Dictionary] = [
	{"at": Vector3(-0.42, 1.32, 0), "title": "Golden Dusk", "for": "Best Evening, 1974. And every year since.", "kind": "star"},
	{"at": Vector3(0.05, 1.32, 0), "title": "The Lamplighter Cup", "for": "For leaving it on.", "kind": "cup"},
	{"at": Vector3(0.46, 1.32, 0), "title": "Steady Hand", "for": "Camera 2, for eleven years without a tremor.", "kind": "hand"},
	{"at": Vector3(-0.42, 0.86, 0), "title": "Viewers' Choice", "for": "Chosen by a viewer.", "kind": "cup"},
	{"at": Vector3(0.05, 0.86, 0), "title": "Silver Kettle", "for": "Soup With Marian. Third place, first helping.", "kind": "kettle"},
	{"at": Vector3(0.46, 0.86, 0), "title": "High Score", "for": "Quiz Tower, all seasons. Awarded to Ivy. Uncollected.", "kind": "star"},
]

var _panes: Array[Node3D] = []
var _open := false
var _door: Interactable
var _places: Array[Interactable] = []


func _ready() -> void:
	for i: int in 2:
		var pane := pivot(Vector3(-0.35 + i * 0.7, 1.12, 0.185 + i * 0.012))
		box(Vector3(0.71, 0.96, 0.006), Vector3.ZERO, "#cfe0e0 r0.05 a0.1", pane)
		rounded(Vector3(0.03, 0.09, 0.012), 0.005, Vector3(-0.31 + i * 0.62, 0, 0.004), "#b08a45 r0.3 m1", pane)
		_panes.append(pane)
	lamp(Vector3(0, 1.5, 0.1), Color("ffd9a0"), 0.8, 1.4)
	for i: int in AWARDS.size():
		var stand := pivot(AWARDS[i].at)
		_fill_place(i, stand)
	_door = handle("Slide the glass open", Vector3(1.4, 1.0, 0.04), Vector3(0, 1.12, 0.2), func(_player: Player) -> void: _slide(not _open))


func _slide(now: bool) -> void:
	_open = now
	sound("tv_drawer", Vector3(0, 1.1, 0.2), -14.0, 1.5)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_panes[0], "position:x", -0.35 if not now else -0.68, 0.5)
	tween.tween_property(_panes[1], "position:x", 0.35 if not now else 0.68, 0.5)
	for pane: Node3D in _panes:
		tween.tween_property(pane, "scale:x", 0.06 if now else 1.0, 0.5)
	# With the glass aside, only its frame can be used to close it.
	var shape := _door.get_node(^"Shape") as CollisionShape3D
	var solid := BoxShape3D.new()
	solid.size = Vector3(1.4, 1.0, 0.04) if not now else Vector3(1.4, 0.08, 0.06)
	shape.shape = solid
	shape.position.y = 0.0 if not now else -0.47
	_door.prompt = "Slide the glass " + ("shut" if now else "open")
	for place: Interactable in _places:
		place.enabled = now


func _fill_place(i: int, stand: Node3D) -> void:
	var award := AWARDS[i]
	var held := Held.new(StringName("award:%d" % i), award.title, Vector3(0.12, 0.24, 0.12))
	_model(award.kind, held)
	held.mass = 0.9
	held.verb = "Read the plate"
	held.pose = Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.17, -0.32, -0.5))
	held.on_use = func(player: Player) -> void: Captions.say(player, "%s. %s" % [award.title, award.for], 5.0)
	stand.add_child(held)
	var place := Interactable.new()
	place.prompt = "Take the " + String(award.title).trim_prefix("The ")
	place.enabled = false
	place.position = Vector3(0, 0.14, 0)
	stand.add_child(place)
	Blocks.add_shape(place, "Shape", Vector3(0.22, 0.3, 0.2), Vector3.ZERO)
	_places.append(place)
	place.used.connect(func(player: Player) -> void:
		var hands := Hands.of(player)
		if held.get_parent() == stand:
			stand.remove_child(held)
			hands.take(held)
			place.prompt = "Put it back"
			sound("click", award.at, -10.0, 0.8)
		elif hands.item == held:
			hands.give()
			stand.add_child(held)
			held.transform = Transform3D.IDENTITY
			place.prompt = "Take the " + String(award.title).trim_prefix("The ")
			sound("click", award.at, -8.0, 0.7))


func _model(kind: String, parent: Node3D) -> void:
	const GOLD := "#b08a45 r0.25 m1"
	rounded(Vector3(0.11, 0.045, 0.11), 0.006, Vector3(0, 0.0225, 0), "wood", parent)
	box(Vector3(0.07, 0.02, 0.002), Vector3(0, 0.022, 0.056), GOLD, parent)
	match kind:
		"star":
			lathe([Vector2(0.03, 0.045), Vector2(0.008, 0.07), Vector2(0.007, 0.13), Vector2(0.012, 0.14)], Vector3.ZERO, GOLD, parent)
			var outline := PackedVector2Array()
			for i: int in 10:
				outline.append(Vector2.from_angle(PI / 2.0 + i * TAU / 10.0) * (0.062 if i % 2 == 0 else 0.027))
			part(Shapes.prism(outline, 0.016, Blocks.material(GOLD)), Vector3(0, 0.195, 0), parent)
		"cup":
			lathe([Vector2(0.034, 0.045), Vector2(0.01, 0.06), Vector2(0.008, 0.1), Vector2(0.045, 0.13), Vector2(0.058, 0.2), Vector2(0.053, 0.2), Vector2(0.04, 0.135), Vector2(0.0, 0.12)], Vector3.ZERO, GOLD, parent)
			for side: float in [-1.0, 1.0]:
				tube([Vector3(side * 0.05, 0.185, 0), Vector3(side * 0.085, 0.18, 0), Vector3(side * 0.08, 0.145, 0), Vector3(side * 0.048, 0.138, 0)], 0.005, GOLD, parent)
		"hand":
			rounded(Vector3(0.09, 0.055, 0.05), 0.008, Vector3(0, 0.17, 0), GOLD, parent) # A camera on its post.
			lathe([Vector2(0.03, 0.045), Vector2(0.008, 0.06), Vector2(0.008, 0.145)], Vector3.ZERO, GOLD, parent)
			var lens := cylinder(0.018, 0.045, Vector3(0, 0.17, 0.045), GOLD, parent)
			lens.rotation.x = PI / 2.0
		"kettle":
			lathe([Vector2(0.03, 0.045), Vector2(0.058, 0.06), Vector2(0.062, 0.1), Vector2(0.03, 0.14), Vector2(0.008, 0.15), Vector2(0.0, 0.16)], Vector3.ZERO, "#c8ccd0 r0.2 m1", parent)
			tube([Vector3(0.055, 0.085, 0), Vector3(0.09, 0.11, 0), Vector3(0.1, 0.14, 0)], 0.008, "#c8ccd0 r0.2 m1", parent)
			tube([Vector3(-0.05, 0.12, 0), Vector3(-0.045, 0.19, 0), Vector3(0.045, 0.19, 0), Vector3(0.05, 0.12, 0)], 0.005, "#17181a r0.4", parent)
