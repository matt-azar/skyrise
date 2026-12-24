extends Prop
## A wall case of butterflies and moths. Using it moves the eyes from one kind
## to the next and names each.

const SIZE := Vector2(5.8, 2.36)
const COLUMNS := 8
const LOW := 0.62 # The bottom of the case above the floor.
const CELL := Vector2(0.7, 0.55)
const SPREAD_CM := 24.0

var chosen := 0

var _station: PropStation


func _ready() -> void:
	var kinds := MuseumInsects.species()
	var wings := MuseumInsects.pen(MuseumInsects.wing_material())
	var bodies := MuseumInsects.pen(MuseumInsects.body_material())
	var random := RandomNumberGenerator.new()
	random.seed = 1931
	for kind: int in kinds.size():
		var middle := _middle(kind)
		var span := clampf(float(kinds[kind].span) / SPREAD_CM, 0.28, 0.85)
		var big := 0.2 * (0.62 + 0.5 * span) # Small kinds are shown enlarged, as the plaque says.
		_pin(wings, bodies, kind, middle + Vector3(0, 0.07, 0), big, random, 1.0)
		for i: int in 4: # A row of the same kind below, no two quite alike.
			var at := middle + Vector3((i - 1.5) * 0.152, -0.185, 0)
			_pin(wings, bodies, kind, at, 0.062 + 0.012 * span, random, random.randf_range(0.78, 1.0))
		words(kinds[kind].latin, 0.021, middle + Vector3(0, -0.118, 0.0), Color("2b251d"), "typed")
		await FloorManager.breathe(self)
	part(wings.commit(), Vector3.ZERO)
	await FloorManager.breathe(self)
	part(bodies.commit(), Vector3.ZERO)
	_station = station("Look closer", "[WASD]  Next butterfly", Vector3(SIZE.x, SIZE.y, 0.12), Vector3(0, LOW + SIZE.y / 2.0, 0.08),
			Vector3(0, 1.6, 0.9), Vector3(0, 1.6, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show.bind(true))
	_station.finished.connect(Captions.hush.bind(self))
	_station.used.connect(_choose_nearest)


func choose(kind: int) -> void:
	chosen = clampi(kind, 0, MuseumInsects.species().size() - 1)
	_show(false)


func _choose_nearest(player: Player) -> void:
	var ray := -player.camera.global_basis.z
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * ray
	if absf(way.z) < 0.01:
		return
	var hit := from + way * (-from.z / way.z)
	var best := INF
	for kind: int in MuseumInsects.species().size():
		var away := _middle(kind).distance_to(Vector3(hit.x, hit.y, 0))
		if away < best:
			best = away
			chosen = kind


func _show(at_once: bool) -> void:
	var one: Dictionary = MuseumInsects.species()[chosen]
	var middle := _middle(chosen) + Vector3(0, -0.02, 0)
	var view := Transform3D(Basis.IDENTITY, middle + Vector3(0, 0, 0.46))
	var goal := _station.global_transform.affine_inverse() * global_transform * view
	if at_once:
		_station.view.transform = goal
	else:
		sound("click", middle, -18.0, 1.4)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_station.view, "transform", goal, 0.3)
	if at_once or _station.in_use():
		Captions.say(self, "%s  (%s)\n%s. Wingspan %d cm." % [one.name, one.latin, one.where, int(one.span)], 8.0)


func _on_pressed(event: InputEvent) -> void:
	var count := MuseumInsects.species().size()
	if event.is_action_pressed(&"right") and chosen % COLUMNS < COLUMNS - 1:
		choose(chosen + 1)
	elif event.is_action_pressed(&"left") and chosen % COLUMNS > 0:
		choose(chosen - 1)
	elif event.is_action_pressed(&"back") and chosen + COLUMNS < count:
		choose(chosen + COLUMNS)
	elif event.is_action_pressed(&"forward") and chosen >= COLUMNS:
		choose(chosen - COLUMNS)


func _middle(kind: int) -> Vector3:
	return Vector3((kind % COLUMNS - (COLUMNS - 1) / 2.0) * CELL.x, LOW + SIZE.y - 0.08 - CELL.y * (kind / COLUMNS + 0.5), 0.046)


func _pin(wings: SurfaceTool, bodies: SurfaceTool, kind: int, at: Vector3, half: float, random: RandomNumberGenerator, shade: float) -> void:
	var place := Transform3D(Basis(Vector3.BACK, random.randf_range(-0.035, 0.035)), at)
	MuseumInsects.add_butterfly(wings, bodies, kind, place, half, random.randf_range(0.14, 0.34), shade)
	MuseumInsects.add_line(bodies, at + Vector3(0, 0, -0.012), at + Vector3(0, 0, 0.032), 0.0011, Color("b8b8b0"))
