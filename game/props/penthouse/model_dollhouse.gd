class_name PenthouseDollhouse
extends Prop
## The penthouse at 1:16, both storeys side by side, built from the floor's own
## data. The brass figure stands where the player stands. The green one is in
## some other room, and only moves now and then, when nobody is looking at it.

const SCALE := 1.0 / 16.0
const GROUP := &"penthouse_dollhouse"
const TOP := 0.8 # The table's height.
const PLACES: Array[Vector3] = [Vector3(-1.31, TOP, 0), Vector3(1.31, TOP, 0)]
const WATCHED := 9.0 # Farther off than this counts as not looking.
const NAMES := {"game_room": "The game room", "model_room": "This room"}

var storeys: Array[PenthouseMini.Storey] = []
## Kept for the next visit, since reading them takes about a second.
static var _kept: Array[PenthouseMini.Storey] = []
static var _kept_paths := PackedStringArray()
static var _kept_castle := false ## Whether those are the rooms in the finale's castle, which has one storey.
## Where the green figure is: storey and room.
var other_storey := 0
var other_room := ""
## The room under the magnifier, counted through every room of both storeys.
var under_glass := 0

var _tables: Array[Node3D] = []
var _figure: Node3D
var _other: Node3D
var _chair: Node3D
var _lens: Node3D
var _station: PropStation
var _task := -1
var _fresh: Array[PenthouseMini.Storey] = [] # What the thread made.
var _step := 0
var _sizes := {}
var _paths := PackedStringArray()
var _random := RandomNumberGenerator.new()
var _unseen := 0.0
var _since := 0.0
var _zoom := 1.0
var _pan := Vector2.ZERO
var _eye := Vector3.ZERO
var _look := Vector3.ZERO


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_random.seed = Time.get_ticks_usec()
	for place: Vector3 in PLACES:
		_tables.append(pivot(place))
	_figure = _make_figure("pent_brass", 1.75 * SCALE)
	_other = _make_figure("#28594b m0.35 r0.5", 1.5 * SCALE)
	_figure.hide()
	_other.hide()
	_lens = pivot(Vector3(0.0, TOP, 1.0))
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(cos(TAU * i / 32.0) * 0.105, 0, sin(TAU * i / 32.0) * 0.105))
	tube(rim, 0.008, "pent_brass", _lens).position.y = 0.36
	part(Shapes.sphere(Vector3(0.2, 0.02, 0.2), Blocks.material("glass")), Vector3(0, 0.36, 0), _lens)
	tube([Vector3(0, 0.36, 0.105), Vector3(0, 0.36, 0.2), Vector3(0, 0.33, 0.235)], 0.007, "pent_brass", _lens)
	cylinder(0.014, 0.12, Vector3(0, 0.3, 0.24), "pent_walnut", _lens)
	tube([Vector3(0, 0.25, 0.24), Vector3(0, 0.012, 0.24)], 0.006, "pent_brass", _lens)
	cylinder(0.055, 0.014, Vector3(0, 0.007, 0.24), "pent_brass", _lens)
	_station = station("Look into the rooms", "[A] [D]  Next room   [Mouse]  Look around   [Wheel]  Closer   [Esc]  Step back", Vector3(0.34, 0.45, 0.34), Vector3(0.0, TOP + 0.22, 1.2), Vector3(0, 1.4, 1.2), Vector3(0, TOP, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void: _lens.show())
	if _kept_castle != Building.with_finale:
		_kept_castle = Building.with_finale
		_kept = []
		_kept_paths = PackedStringArray()
	if _kept.is_empty():
		_task = WorkerThreadPool.add_task(func() -> void: _paths = _kept_paths if not _kept_paths.is_empty() else PenthouseMini.models())
	else:
		FloorManager.when_complete(func() -> void:
			storeys = _kept
			_build())


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_kept_paths = _paths # Whoever leaves early finds this much done next time.
		_kept = _fresh


func capture() -> Variant:
	return [other_storey, other_room]


func restore(state: Variant) -> void:
	other_storey = int(state[0])
	other_room = String(state[1])


## A turned figure like a chess piece. Its hat brim shows which way it faces.
func _make_figure(material: String, tall: float) -> Node3D:
	var root := pivot(Vector3.ZERO)
	var unit := tall / 10.0
	lathe([Vector2(0, 0), Vector2(1.5 * unit, 0), Vector2(1.6 * unit, 0.25 * unit), Vector2(1.3 * unit, 0.5 * unit), Vector2(0.95 * unit, 0.8 * unit), Vector2(0.75 * unit, 3.6 * unit), Vector2(0.9 * unit, 5.8 * unit), Vector2(1.15 * unit, 7.0 * unit), Vector2(0.85 * unit, 7.5 * unit), Vector2(0.4 * unit, 7.7 * unit), Vector2(0.38 * unit, 8.0 * unit)], Vector3.ZERO, material, root)
	ball(0.92 * unit, Vector3(0, 8.8 * unit, 0), material, root)
	var brim := part(Shapes.sphere(Vector3(1.9, 0.3, 2.4) * unit, Blocks.material(material)), Vector3(0, 9.25 * unit, -0.55 * unit), root)
	brim.rotation.x = 0.12
	rounded(Vector3(0.5, 0.3, 1.5) * unit, 0.1 * unit, Vector3(0, 6.2 * unit, -1.2 * unit), material, root) # Hands, held in front.
	return root


func is_built() -> bool:
	return not storeys.is_empty()


func _process(delta: float) -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_next_step()
		return
	if not is_built() or not PenthouseModelKit.near(self, WATCHED):
		_unseen += delta
		_since += delta
		if _unseen > 4.0 and _since > 90.0 and is_built():
			_move_other()
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_show_player(player)
	_watch_other(player, delta)
	if _station.in_use():
		_look_in(delta)


## Reading the data happens on a thread, between looks at what is loaded.
func _next_step() -> void:
	_step += 1
	if _step == 1:
		for path: String in _paths:
			# Only what the floor has loaded anyway.
			if ResourceLoader.has_cached(path):
				var known := _measure(load(path) as PackedScene)
				if not known.is_empty():
					_sizes[path] = known
		var found: Array = []
		_task = WorkerThreadPool.add_task(func() -> void:
			found.append_array(PenthouseMini.read(_sizes))
			_fresh.assign(found))
	else:
		_kept = _fresh
		storeys = _fresh
		_build()



## The bounds of a model and a color for it, or nothing.
func _measure(scene: PackedScene) -> Array:
	var root := scene.instantiate() as Node3D
	if root == null:
		return []
	var bounds := AABB()
	var color := Color(0.36, 0.28, 0.2)
	var first := true
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		var place := Transform3D.IDENTITY
		var up: Node = node
		while up != root and up is Node3D:
			place = (up as Node3D).transform * place
			up = up.get_parent()
		var here := place * mesh.get_aabb()
		bounds = here if first else bounds.merge(here)
		first = false
	root.free()
	return [] if first else [bounds, "#" + color.to_html(false)]


func _build() -> void:
	for i: int in mini(storeys.size(), PLACES.size()):
		var house := part(PenthouseMini.mesh_of(storeys[i]), Vector3.ZERO, _tables[i])
		house.name = "House"
		house.scale = Vector3.ONE * SCALE
	_figure.show()
	_other.show()
	if other_room.is_empty() or other_storey >= storeys.size() or not storeys[other_storey].rooms.has(other_room):
		_move_other()
	else:
		_place_other()
	if int(Facts.value(PenthouseModelKit.STEPS, 0)) >= 4:
		add_chair()


## The storey the player is on. Until both share one floor, each is its own level.
func storey_of(player: Node3D) -> int:
	var floors := FloorManager.containing(self)
	if floors == null:
		return 0
	var number := 0
	var done: Array[String] = []
	for stop: Dictionary in Building.stops():
		if int(stop.level) == floors.level:
			number = done.size()
		if String(stop.floor).begins_with("penthouse") and not stop.floor in done:
			done.append(stop.floor)
	if player.global_position.y - Building.elevation(floors.level) > 3.0:
		number += 1
	return mini(number, mini(storeys.size(), PLACES.size()) - 1)


func _on_plan(player: Node3D) -> Vector2:
	return Vector2(player.global_position.x, player.global_position.z) - PenthouseMini.origin()


## A spot in the dollhouse, from a place on the plan in real meters.
func spot(storey: int, at: Vector2) -> Vector3:
	return PLACES[storey] + Vector3(at.x, 0, at.y) * SCALE


func _show_player(player: Player) -> void:
	var storey := storey_of(player)
	# The building's plan has its origin at the elevator, straight above the street.
	_figure.position = spot(storey, _on_plan(player))
	_figure.rotation.y = player.yaw - global_rotation.y


func _watch_other(player: Player, delta: float) -> void:
	var camera := player.camera
	var at := _other.global_position
	var watched := camera.is_position_in_frustum(at) or camera.is_position_in_frustum(at + Vector3.UP * 0.1)
	_unseen = 0.0 if watched else _unseen + delta
	_since += delta
	var here := PenthouseMini.room_at(storeys[storey_of(player)], _on_plan(player))
	if not watched and _unseen > 0.7 and (_since > 90.0 or (here == other_room and storey_of(player) == other_storey)):
		_move_other()


## Puts the green figure in a room the player is not in.
func _move_other() -> void:
	_since = 0.0
	_unseen = 0.0
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var own := storey_of(player) if player != null else 0
	var here := PenthouseMini.room_at(storeys[own], _on_plan(player)) if player != null else ""
	var choices: Array[Array] = []
	for i: int in mini(storeys.size(), PLACES.size()):
		for room: String in storeys[i].rooms:
			if not (i == own and room == here) and not (i == other_storey and room == other_room):
				choices.append([i, room])
	if choices.is_empty():
		return
	var choice := choices[_random.randi() % choices.size()]
	other_storey = choice[0]
	other_room = choice[1]
	_place_other()


func _place_other() -> void:
	_other.position = spot(other_storey, PenthouseMini.free_spot(storeys[other_storey], other_room, _random))
	_other.rotation.y = _random.randf() * TAU


## The chair from the workbench, set down in the dining room.
func add_chair() -> void:
	if _chair != null or not is_built():
		return
	var room := "dining" if storeys[0].rooms.has("dining") else storeys[0].rooms.keys()[0] as String
	var steady := RandomNumberGenerator.new()
	steady.seed = 9
	_chair = pivot(spot(0, PenthouseMini.free_spot(storeys[0], room, steady)))
	PenthouseWorkbench.tiny_chair(self, _chair, 4, 1.0)
	_chair.rotation.y = 2.4
	Blocks.light_from_probes(_chair)


## Storey and room of each stop of the magnifier.
func stops() -> Array[Array]:
	var result: Array[Array] = []
	for i: int in mini(storeys.size(), PLACES.size()):
		for room: String in storeys[i].rooms:
			result.append([i, room])
	return result


static func name_of(room: String) -> String:
	return NAMES.get(room, "The " + room.replace("_", " "))


func _begin() -> void:
	if not is_built():
		_station.leave()
		return
	_lens.hide()
	_zoom = 1.0
	var player := _station.player
	var here := PenthouseMini.room_at(storeys[storey_of(player)], _on_plan(player))
	for i: int in stops().size():
		if stops()[i][0] == storey_of(player) and stops()[i][1] == here:
			under_glass = i
	_show_room(0)
	_look = _aim_of()[1]
	_eye = _aim_of()[0]


func _show_room(step: int) -> void:
	under_glass = posmod(under_glass + step, stops().size())
	_pan = Vector2.ZERO
	var stop := stops()[under_glass]
	var room: String = stop[1]
	Captions.say(self, name_of(room) + ".", 3.0)
	# The glass itself waits over whatever was looked at last.
	var at := spot(stop[0], storeys[stop[0]].rooms[room].get_center())
	_lens.position = Vector3(at.x, TOP, 0.98)


## Where the eye and its target belong for the current room.
func _aim_of() -> Array[Vector3]:
	var stop := stops()[under_glass]
	var area: Rect2 = storeys[stop[0]].rooms[stop[1]]
	var middle := spot(stop[0], area.get_center())
	var span := maxf(area.size.x * 0.62, area.size.y) * SCALE
	var back := Vector3(sin(_pan.x) * 0.72, 0.8 + _pan.y, cos(_pan.x) * 0.72).normalized()
	return [middle + back * (span * 0.95 + 0.14) * _zoom, middle + Vector3.UP * 0.04]


func _look_in(delta: float) -> void:
	var goal := _aim_of()
	var ease_by := 1.0 - exp(-5.0 * delta)
	_eye = _eye.lerp(goal[0], ease_by)
	_look = _look.lerp(goal[1], ease_by)
	var from := to_global(_eye)
	_station.aim(Transform3D(Basis.looking_at(to_global(_look) - from), from))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var moved := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_pan = Vector2(clampf(_pan.x - moved.x, -1.2, 1.2), clampf(_pan.y + moved.y, -0.55, 1.6))
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(_zoom * 0.88, 0.35)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(_zoom / 0.88, 1.6)
		elif button == MOUSE_BUTTON_LEFT:
			_show_room(1)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
		_show_room(1)
	elif event.is_action_pressed(&"left"):
		_show_room(-1)
