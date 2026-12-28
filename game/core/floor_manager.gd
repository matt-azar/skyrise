class_name FloorManager
extends Node3D
## Keeps exactly one floor loaded, at its true height above the street.
##
## A floor can have several storeys, each its own level, joined by stairs. They
## are one scene, and `level` follows the player from storey to storey.
##
## Nodes in the "persist" group with `capture()` and `restore(state)` keep their
## state per level, so the same floor scene can serve several levels.

signal floor_entered(level: int)
## A floor was loaded or unloaded.
signal coming ## The old floor is gone and none of the new one is in yet. `level` is the new one.
signal changed
## A piece of the floor came in, and its longest step took this. For measuring.
signal added(piece: Node, microseconds: int)
## How much of the coming floor is there, from 0 to 1, for the loading screen.
signal progressed(share: float)
## Like the tree's process_frame. Waiting for our own signal is safe if the game
## closes meanwhile.
signal _frame

const PERSIST := &"persist"
## Finds the building's one FloorManager without searching the tree.
const GROUP := &"floor_manager"
## Microseconds of work in each frame, while the elevator moves and otherwise.
const RIDE_BUDGET := 8000
const BUDGET := 60000
const COMPILE_BUDGET := 30000 # While the loading screen shows how it goes.

## Added last, in the order they have in the scene.
const LATE: Array[String] = ["Props", "Lights", "Reflections"]

## What each floor's props load as they come in. Written by scripts/bench --loads.
const LOADS := "res://data/loads.json"
## Materials with every mix of features that props ask for in code, and which floors
## need which, with the shader files they use. Godot compiles a shader for each mix.
## Also from scripts/bench --loads.
const LOOKS := "res://data/looks.tres"
const READERS := 4
## Pieces shown in each frame after a swap, fewest and most, and the microseconds a
## frame may take before the next one shows fewer.
const SHOWN := Vector2i(16, 128)
const LONG_FRAME := 25000

## The part of loading a floor that is reading it. The rest is adding it.
const READING := 0.6

const NOWHERE := Vector3(0, -20000, 0)
const NEAR := 0.4 # Metres from a storey's floor that count as being on it.

## The loaded level, or 0 while there is none.
var level := 0
## The level of the loaded floor's lowest storey. State is saved under it.
var base := 0
var floor_root: Node3D
## False while there is no floor or some of it is still to come.
var is_complete := false

## The manager that is putting a floor together, if any.
static var _loading: FloorManager
static var _when_complete: Array[Callable] = []

## Whether floors are read on other threads. Without a screen, Godot keeps its
## textures and materials in lists that two threads must not touch at once. That
## gave the odd "Parameter "t" is null" in tests, so there it all happens in turn.
static var reads_ahead := DisplayServer.get_name() != "headless"

## The game is closing, so the reading thread gives up as soon as it can.
static var _is_closing := false

## How much of the floor's files the reading thread has read, from 0 to 1.
static var _read_share := 0.0

## Compiled already. Kept, so that none is compiled twice.
static var _compiled: Dictionary[String, Resource] = {}

static var _bake_keys: Dictionary[String, String] = {}

## What is added to the tree: the floor, or the lit scene holding it.
var _holder: Node3D
var _reader: Thread
var _to_come: Array[Piece] = []
var _storeys: PackedFloat32Array # How high each of the floor's storeys starts.
var _lightmap: LightmapGI
var _grid: Dictionary # For LampLight, or empty.
var _lamp_light: LampLight
var _clearing := false
var _old: Node3D # Out of the tree, and being freed.
var _is_reading := false
var _is_swap := false
var _doing := ""
var _budget := BUDGET
var _slice_began := 0
var _came: Dictionary[Node, bool] = {} # The pieces that are in, some still in their _ready,
# and how many of those are waiting.
var _waiting := 0
var _step_began := 0
var _longest_step := 0


## A part of the floor that waits for its turn to be added.
class Piece:
	var node: Node
	var parent: Node
	var owner: Node


## A floor as the reading thread hands it over.
class Reading:
	var holder: Node3D
	var root: Node3D
	var lightmap: LightmapGI
	var grid: Dictionary
	var is_stale := false
	var pieces: Array[Piece] = []
	var kept: Array[Resource] = [] # Read ahead for the props to find as they come in.

	## Leaves the bare floor and lists the rest in the order to add it. Props come
	## after everything they stand on or belong to, such as walls, doors and what
	## was added by hand in floor.tscn.
	func take_apart() -> void:
		var last: Array[Piece] = []
		for group: Node in FloorManager._groups_of(root):
			var is_shell := String(group.name) not in LATE
			for node: Node in group.get_children():
				var piece := Piece.new()
				piece.node = node
				piece.parent = group
				piece.owner = node.owner
				node.owner = null
				group.remove_child(node)
				(pieces if is_shell else last).append(piece)
		for node: Node in root.get_children():
			if node.name != &"Generated":
				var piece := Piece.new()
				piece.node = node
				piece.parent = root
				piece.owner = node.owner
				node.owner = null
				root.remove_child(node)
				pieces.append(piece)
		pieces.append_array(last)


## The manager whose floor holds a node, or null.
static func containing(node: Node) -> FloorManager:
	var parent := node.get_parent()
	while parent != null and not parent is FloorManager:
		parent = parent.get_parent()
	return parent as FloorManager


func _ready() -> void:
	add_to_group(GROUP)
	get_tree().process_frame.connect(_frame.emit)
	Settings.graphics_changed.connect(_on_graphics_changed)


## Leaves the floor that is coming as it is, because the game is closing.
func halt() -> void:
	_is_closing = true
	if get_tree().process_frame.is_connected(_frame.emit):
		get_tree().process_frame.disconnect(_frame.emit)
	while _reader != null and _reader.is_alive():
		await get_tree().process_frame


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: # Closed in the middle of a ride.
		if _reader != null and _reader.is_started():
			while _reader.is_alive(): # It may be waiting for the renderer, which waits for us.
				RenderingServer.force_sync()
				OS.delay_msec(1)
			var found := _reader.wait_to_finish() as Reading
			if found != null and is_instance_valid(found.holder):
				found.holder.free()
				_to_come = found.pieces
				_lightmap = found.lightmap
		for piece: Piece in _to_come:
			if is_instance_valid(piece.node):
				piece.node.free()
		if is_instance_valid(_lightmap) and not _lightmap.is_inside_tree():
			_lightmap.free()
		if is_instance_valid(_old):
			_old.free()
		if _loading == self:
			_loading = null
			_when_complete.clear()


## Calls something once the floor being loaded is complete and has its saved state
## back, or at the end of this frame if no floor is loading.
##
## Props come in a few at a time while the elevator moves, so a prop's _ready
## cannot count on the props after it. This is the place to look for them.
static func when_complete(action: Callable) -> void:
	if _loading == null:
		action.call_deferred()
	else:
		_when_complete.append(action)


## For a prop whose _ready takes long: `await FloorManager.breathe(self)` between
## its parts lets a frame pass when one is due. Nothing else comes in or is
## restored before that _ready is done. Outside a ride it does not wait, and
## neither does it for a prop inside another, which would not wait for it.
static func breathe(prop: Node) -> void:
	if _loading == null or not _loading._came.has(prop):
		return
	_loading._waiting += 1
	_loading._longest_step = maxi(_loading._longest_step, Time.get_ticks_usec() - _loading._step_began)
	await _loading._breathe()
	_loading._step_began = Time.get_ticks_usec()
	_loading._waiting -= 1


## True while the floor a node belongs to is still coming in.
static func is_coming(node: Node) -> bool:
	return _loading != null and _loading.is_ancestor_of(node)


## Waits until the floor is complete, or a frame if none is being loaded.
static func completed(prop: Node) -> void:
	await prop.get_tree().process_frame
	while _loading != null and _loading.is_ancestor_of(prop):
		await prop.get_tree().process_frame


## A node and the others under its parent, with those that have not come in yet.
static func siblings(node: Node) -> Array[Node]:
	var result := node.get_parent().get_children()
	if _loading != null:
		for piece: Piece in _loading._to_come:
			if piece.parent == node.get_parent():
				result.append(piece.node)
	return result


func unload_floor() -> void:
	if floor_root == null or not is_complete:
		return
	capture()
	remove_child(_holder) # First, as leaving props may still ask where they are.
	_let_go().queue_free()


## Unloads the floor over several frames, so the elevator keeps moving.
func clear_floor() -> void:
	while _loading != null or _clearing or _is_reading:
		await _frame
	if floor_root == null or not is_complete:
		return
	_clearing = true
	_doing = "saving"
	capture()
	await _breathe(true)
	_doing = "taking out the old floor"
	remove_child(_holder) # First, as leaving props may still ask where they are.
	_old = _let_go()
	_begin_slice(RIDE_BUDGET)
	await _breathe(true)
	await _free_old()


func _free_old() -> void:
	_clearing = true
	_doing = "freeing"
	# Freeing a floor in one go takes about as long as building it.
	var pieces: Array[Node] = _groups_of(_old)
	pieces.reverse()
	for group: Node in pieces:
		for i: int in range(group.get_child_count() - 1, -1, -1):
			group.get_child(i).free()
			await _breathe()
	_old.free()
	_old = null
	_clearing = false


## Hands over the old floor, which has just left the tree.
func _let_go() -> Node3D:
	var old := _holder
	# A reflection may still wait to be drawn, and Godot goes on trying until it is freed.
	for group: Node in _groups_of(old):
		if group.name == &"Reflections":
			group.free()
	_holder = null
	floor_root = null
	is_complete = false
	level = 0
	base = 0
	if not _is_swap: # Then `changed` comes once, when the next floor is complete.
		changed.emit()
	return old


## Loads a level in the background and adds it a little at a time. Returns false
## if it cannot be loaded. During a ride, each frame is kept short. Otherwise
## nobody is moving, and it takes longer steps to be done sooner.
##
## For a player who walks from one floor to the other, give `underfoot`. It gets a
## node and says whether it belongs to what the player is shut in, such as a
## stairwell that both floors have at the same place. The old floor then stays until
## the new one has been read, and they change places within one frame, but only those
## pieces of the new one are there and awake. The rest comes in short frames, so keep
## the player from leaving or looking out until `is_complete`. `changed` is emitted
## once, after that. Such a piece must do without `breathe()` and without the rest.
func load_floor(new_level: int, riding := false, underfoot := Callable()) -> bool:
	while _loading != null or _clearing or _is_reading: # One at a time.
		await _frame
	var stop := Building.stop_at(new_level)
	if stop.is_empty():
		push_error("No elevator stop at level %d" % new_level)
		return false
	if new_level != level and holds(new_level):
		level = new_level
		return true
	_is_reading = true # The old floor goes on as usual meanwhile.
	_doing = "reading"
	var found: Reading
	_read_share = 0.0
	if reads_ahead:
		_reader = Thread.new()
		_reader.start(_read.bind(String(stop.floor)))
		while _reader.is_alive():
			await _frame
			progressed.emit(_read_share * READING)
		found = _reader.wait_to_finish() as Reading
		_reader = null
	else:
		found = _read(stop.floor)
	_is_reading = false
	if found.holder == null:
		return false
	if found.is_stale:
		push_warning("Floor %s changed since it was baked. Run scripts/bake %s." % [stop.floor, stop.floor])
	_is_swap = underfoot.is_valid() and is_complete
	if _is_swap:
		capture()
		remove_child(_holder)
		_old = _let_go()
	else:
		unload_floor()
	_loading = self
	_doing = "adding"
	_begin_slice(RIDE_BUDGET if riding or _is_swap else BUDGET)
	level = new_level
	base = Building.base_of(new_level)
	Visited.here = new_level
	coming.emit()
	_holder = found.holder
	floor_root = found.root
	_holder.position.y = Building.elevation(base)
	_storeys = RoomReflections.heights(String(stop.floor), _holder.position.y)
	_holder.process_mode = Node.PROCESS_MODE_DISABLED # Nothing runs until all is there.
	_to_come = found.pieces
	var pieces := maxi(_to_come.size(), 1)
	_lightmap = found.lightmap
	_grid = found.grid
	add_child(_holder)
	var awake: Array[Node] = []
	if _is_swap:
		for piece: Piece in _to_come.filter(func(piece: Piece) -> bool: return underfoot.call(piece.node)):
			_to_come.erase(piece)
			piece.node.process_mode = Node.PROCESS_MODE_PAUSABLE # Or it is not solid yet.
			awake.append(piece.node)
			await _add(piece)
		await _breathe(true)
	# After a swap, reflections wait until there is something to mirror.
	while not _to_come.is_empty() and not (_is_swap and _to_come[0].parent.name == &"Reflections"):
		await _breathe()
		await _add(_to_come.pop_front())
		progressed.emit(lerpf(1.0, READING, float(_to_come.size()) / pieces))
	while _waiting > 0:
		await _frame
	_doing = "hanging cameras"
	await Cctv.install(floor_root, stop.floor, _breathe)
	_doing = "restoring"
	var saved: Dictionary = Save.section("floors").get(str(base), {})
	for node: Node in _persistent():
		await _breathe()
		var key := String(floor_root.get_path_to(node))
		if saved.has(key):
			node.call(&"restore", saved[key])
	_doing = "completing"
	while not _when_complete.is_empty():
		await _breathe()
		var action: Callable = _when_complete.pop_front()
		if action.is_valid():
			action.call()
	await _breathe(true)
	_doing = "lighting"
	var hidden: Array[Node3D] = []
	if _is_swap:
		hidden = _hide_pieces(awake)
		await _breathe(true)
	if _lightmap != null: # It looks for its meshes once, as it comes in.
		var lightmap := _lightmap
		_lightmap = null
		_holder.add_child(lightmap)
		lightmap.owner = _holder
		await _breathe(true)
		if not _grid.is_empty():
			await _spare_lamps(lightmap)
			await _breathe(true)
	if _is_swap:
		_doing = "showing"
		await _show_pieces(hidden)
		_begin_slice(RIDE_BUDGET)
		while not _to_come.is_empty():
			await _breathe()
			await _add(_to_come.pop_front())
		await _breathe(true)
	Shapes.forget()
	_came.clear()
	_doing = "making solid"
	await _make_solid()
	_doing = "waking"
	_holder.process_mode = Node.PROCESS_MODE_INHERIT
	for node: Node in awake:
		node.process_mode = Node.PROCESS_MODE_INHERIT
	is_complete = true
	_loading = null
	_finish_uploads()
	# Set here, because only tall floors have something to hide behind.
	get_viewport().use_occlusion_culling = floor_root.find_child("Occluder", true, false) != null
	_is_swap = false
	changed.emit()
	if _old != null:
		_begin_slice(RIDE_BUDGET)
		_free_old()
	# Let physics see the new floor before anyone stands on it.
	await get_tree().physics_frame
	await get_tree().physics_frame
	return true


## The physics engine works out what it needs of a mesh to stand on when that first counts
## as solid, some 1 ms for each 1000 triangles. A floor wakes all at once, so this has each
## worked out before, by asking what it touches far away from everything.
func _make_solid() -> void:
	var space := get_world_3d().direct_space_state
	var question := PhysicsShapeQueryParameters3D.new()
	question.transform.origin = NOWHERE
	question.collision_mask = 0
	for node: Node in floor_root.find_children("*", "CollisionShape3D", true, false):
		if not is_instance_valid(node) or (node as CollisionShape3D).disabled:
			continue
		var shape := (node as CollisionShape3D).shape
		if shape is ConcavePolygonShape3D or shape is HeightMapShape3D:
			question.shape = shape
			space.intersect_shape(question, 1)
			await _breathe()


func _spare_lamps(lightmap: LightmapGI) -> void:
	_lamp_light = LampLight.start(floor_root, lightmap, _grid)
	_grid = {}
	for thing: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if is_instance_valid(thing) and thing.is_inside_tree():
			_lamp_light.take_in(thing as GeometryInstance3D)
			await _breathe()
	_lamp_light.take_lamps()


func _on_graphics_changed() -> void:
	if not is_complete: # The next floor asks for itself.
		return
	var lightmap := floor_root.get_node_or_null(^"../Lightmap") as LightmapGI
	if is_instance_valid(_lamp_light): # Afresh, as each choice has its own idea of long.
		_lamp_light.stop()
	_lamp_light = null
	if LampLight.wanted(String(Building.stop_at(level).floor)) and lightmap != null and lightmap.light_data != null:
		_grid = LampLight.grid(LampLight.lamps_of(floor_root), lightmap.light_data.get(&"probe_data"))
		_begin_slice(1 << 40) # All at once: the player is looking at a menu.
		_spare_lamps(lightmap)


## Baked light makes the card prepare everything in view once more, which is a long
## frame if it all happens in one. So a swap hides what is there but the stairs,
## and shows it again a little at a time.
func _hide_pieces(awake: Array[Node]) -> Array[Node3D]:
	var hidden: Array[Node3D] = []
	for group: Node in _groups_of(floor_root):
		for node: Node in group.get_children():
			var piece := node as Node3D
			# What hides other things is slow to put back, and draws nothing itself.
			if piece != null and piece.visible and piece not in awake and piece is not OccluderInstance3D:
				piece.hide()
				hidden.append(piece)
	return hidden


func _show_pieces(hidden: Array[Node3D]) -> void:
	var share := SHOWN.x
	var left := share
	for piece: Node3D in hidden:
		if not is_instance_valid(piece):
			continue
		piece.show()
		left -= 1
		if left == 0:
			var began := Time.get_ticks_usec()
			await _frame
			share = clampi(share / 2 if Time.get_ticks_usec() - began > LONG_FRAME else share * 2, SHOWN.x, SHOWN.y)
			left = share


func _add(piece: Piece) -> void:
	_came[piece.node] = true
	_longest_step = 0
	_step_began = Time.get_ticks_usec()
	piece.parent.add_child(piece.node)
	piece.node.owner = piece.owner
	while _waiting > 0:
		await _frame
	if piece.node is ReflectionProbe:
		RoomReflections.lighten(piece.node as ReflectionProbe, _storeys)
	else:
		RoomReflections.mark(piece.node, _storeys)
	added.emit(piece.node, maxi(_longest_step, Time.get_ticks_usec() - _step_began))


## Everything that needs no scene tree, on a thread of its own. That includes the
## `prepare()` of props that have one, for work that would hold up a frame. It runs
## before _ready and outside the tree.
static func _read(floor_id: String) -> Reading:
	var found := Reading.new()
	if reads_ahead:
		compile(floor_id)
		# A floor's many props are read side by side, and the floor then finds them.
		var paths: Array[String] = []
		QuickScenes.missed() # Those may have been in use for long.
		for entry: String in ResourceLoader.get_dependencies("res://floors/%s/generated.tscn" % floor_id):
			paths.append(entry.get_slice("::", 2) if "::" in entry else entry)
		for path: String in Building.read_json(LOADS).get(floor_id, []):
			if path not in paths and ResourceLoader.exists(path):
				paths.append(path)
		found.kept = _read_together(paths)
		found.kept.append_array(_read_together(["res://floors/%s/generated.tscn" % floor_id])) # Finds all those.
		var read := QuickScenes.missed() # Quicker the next time.
		for thing: Resource in found.kept:
			if thing != null and thing.resource_path in read and not _is_closing:
				QuickScenes.keep(thing.resource_path, thing as PackedScene)
		if _is_closing:
			return found
	var lit := Building.lit_path(floor_id)
	if ResourceLoader.exists(lit):
		# Old baked light would sit in the wrong places, so a changed floor does without.
		# It isn't even read: Godot can crash after a picture that was read here is freed
		# before anything was drawn with it.
		found.is_stale = OS.has_feature("editor") and Building.baked_key(floor_id) != _bake_key(floor_id)
		var scene := load(lit) as PackedScene if not found.is_stale else null
		if scene != null:
			found.holder = scene.instantiate() as Node3D
	if found.holder != null:
		found.root = found.holder.get_node(^"Floor") as Node3D
		found.lightmap = found.holder.get_node_or_null(^"Lightmap") as LightmapGI
		if found.lightmap != null:
			found.lightmap.owner = null
			found.holder.remove_child(found.lightmap)
			var light := found.lightmap.light_data
			if light != null and LampLight.wanted(floor_id):
				found.grid = LampLight.grid(LampLight.lamps_of(found.root), light.get(&"probe_data"))
	else:
		var scene := load(Building.scene_path(floor_id)) as PackedScene
		if scene == null:
			return found
		found.holder = scene.instantiate() as Node3D
		found.root = found.holder
	for node: Node in found.root.find_children("*", "Node3D", true, false):
		if _is_closing:
			return found
		if node.has_method(&"prepare"):
			node.call(&"prepare")
	found.take_apart()
	return found


## Works out a floor's key once. That reads all of its props' files.
static func _bake_key(floor_id: String) -> String:
	if not _bake_keys.has(floor_id):
		_bake_keys[floor_id] = Building.bake_key(floor_id)
	return _bake_keys[floor_id]


## Compiles the shaders a floor will ask for. Godot does not draw while it compiles
## one, for up to 0.1 s, so this takes them one by one and lets it draw in between.
## On several threads they take as long, and nothing is drawn until all are done.
static func compile(floor_id: String) -> void:
	var looks := load(LOOKS)
	for path: String in looks.get_meta(&"shaders").get(floor_id, []):
		if ResourceLoader.exists(path):
			_compile(path, load(path))
	var kinds: Array = looks.get_meta(&"looks")
	for i: int in looks.get_meta(&"floors").get(floor_id, []):
		_compile("look %d" % i, kinds[i])


## Compiles what all floors ask for, a little in each frame. `report` is called with
## how much is done, from 0 to 1. Afterwards Godot has them on disk, for every start
## until one of them changes.
func compile_all(report: Callable) -> void:
	_begin_slice(COMPILE_BUDGET)
	var paths := shader_files()
	var kinds: Array = load(LOOKS).get_meta(&"looks")
	for i: int in paths.size() + kinds.size():
		if i < paths.size():
			if ResourceLoader.exists(paths[i]):
				_compile(paths[i], load(paths[i]), 0)
		else:
			_compile("look %d" % (i - paths.size()), kinds[i - paths.size()], 0)
		report.call(float(i + 1) / (paths.size() + kinds.size()))
		await _breathe()


## The shader files that floors use, each once.
static func shader_files() -> Array[String]:
	var found: Array[String] = []
	for list: Array in (load(LOOKS).get_meta(&"shaders") as Dictionary).values():
		for path: String in list:
			if path not in found:
				found.append(path)
	return found


static func _compile(id: String, what: Resource, rest_msec := 10) -> void:
	if not _compiled.has(id) and not _is_closing:
		what.get_rid()
		_compiled[id] = what
		OS.delay_msec(rest_msec)


## Reads a few files at a time. Asking for all at once would fill Godot's queue, and
## whatever the main thread asks of the same threads would wait behind them.
static func _read_together(paths: Array[String]) -> Array[Resource]:
	var result: Array[Resource] = []
	var asked: Array[String] = []
	for i: int in paths.size() + READERS:
		if i < paths.size() and not _is_closing and QuickScenes.ask(paths[i]) == OK:
			asked.append(paths[i])
		if asked.size() >= READERS or (i >= paths.size() and not asked.is_empty()):
			result.append(QuickScenes.take(asked.pop_front()))
			_read_share = float(result.size()) / paths.size()
	return result


## Makes Godot finish what it is still copying to the card. It copies each layer of a
## picture on its own but only keeps track of the last one, so it can crash once a
## picture with layers, such as baked light, is freed (godotengine/godot#126386).
## Freeing any picture finishes one of its copiers, and there is one for each core.
func _finish_uploads() -> void:
	if RenderingServer.get_rendering_device() == null: # Without a card, or without a screen.
		return
	var dot := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	for i: int in OS.get_processor_count():
		ImageTexture.create_from_image(dot)
		await _frame


## Lets a frame pass if this one has done its share, or in any case with `always`.
func _breathe(always := false) -> void:
	if always or Time.get_ticks_usec() - _slice_began > _budget:
		await _frame
		_slice_began = Time.get_ticks_usec()


func _begin_slice(budget: int) -> void:
	_budget = budget
	_slice_began = Time.get_ticks_usec()


## True if a level is a storey of the loaded floor.
func holds(other: int) -> bool:
	return is_complete and Building.base_of(other) == base \
			and Building.stop_at(other).get("floor") == Building.stop_at(level).floor


## Notices when the player has taken the stairs.
func follow(player: Player) -> void:
	if not is_complete or not player.is_on_floor():
		return
	for stop: Dictionary in Building.storeys(Building.stop_at(level).floor):
		var there := base + int(stop.get("storey", 0))
		if there != level and absf(player.global_position.y - Building.elevation(there)) < NEAR:
			level = there
			announce()
			return


## Call when the player can see the floor.
func announce() -> void:
	Visited.here = 0
	Visited.remember(String(Building.stop_at(level).floor))
	Visited.here = level
	Facts.announce(&"floor_entered", str(level), {"floor": Building.stop_at(level).floor})
	floor_entered.emit(level)


## What the loading is at, for measuring.
func doing() -> String:
	return _doing if _loading == self or _clearing or _is_reading else "resting"


## Copies the loaded floor's state into the save.
func capture() -> void:
	if not is_complete: # A floor half there would forget the other half.
		return
	var state := {}
	for node: Node in _persistent():
		state[String(floor_root.get_path_to(node))] = node.call(&"capture")
	Save.section("floors")[str(base)] = state


func _persistent() -> Array[Node]:
	return get_tree().get_nodes_in_group(PERSIST).filter(
			func(node: Node) -> bool: return floor_root.is_ancestor_of(node))


## The nodes that hold a floor's walls, props, lights and so on. The holder of a
## lit floor will do as well.
static func _groups_of(root: Node) -> Array[Node]:
	var generated := root.get_node_or_null(^"Generated")
	if generated == null:
		generated = root.get_node_or_null(^"Floor/Generated")
	return generated.get_children() if generated != null else [] as Array[Node]
