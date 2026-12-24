class_name Basement
extends Node
## What joins the basement's sections: walking from one to the next, and the
## power to all of them. `Basement.of(node)` finds it from anything down there.
##
## A section is an ordinary floor with its own levels. Sections meet in stairs
## (BasementStair) that stand at the same place in both. While the player is in
## one with the door shut behind them, `cross` swaps the floor around them.

signal power_changed(on: bool)
## The section around the player was swapped.
signal crossed(level: int)

const POWER_OFF := "basement:power_off"
const DARK := "#1b1c1c r0.5"
const FORGET_SECONDS := 20.0
const RECORD_FOR := 800 # Milliseconds for the security cameras, on the stairs.

var crossing := false

var _game: Game
var _coming: Dictionary[String, Resource] = {} # Loaded ahead, or null while loading.
var _forget := 0.0


static func of(node: Node) -> Basement:
	var game := FloorManager.containing(node).get_parent() as Game
	var found := game.get_node_or_null(^"Basement") as Basement
	if found == null:
		found = Basement.new()
		found.name = "Basement"
		found._game = game
		game.add_child(found)
	return found


func _ready() -> void:
	_game.floors.changed.connect(_on_floor_changed)
	_on_floor_changed.call_deferred()


## Quitting in the middle of a load prints errors, so this waits for it.
func _exit_tree() -> void:
	for path: String in _coming:
		if _coming[path] == null:
			ResourceLoader.load_threaded_get(path)
	_coming.clear()


func power() -> bool:
	return not Facts.has(POWER_OFF) or not Facts.value(POWER_OFF)


## Switches the lights and machines of every section. Batteries keep the stairs,
## the elevator and the emergency lamps going.
func set_power(on: bool) -> void:
	if on == power():
		return
	Facts.put(POWER_OFF, not on, ["basement"])
	_light_floor()
	power_changed.emit(on)


## Starts loading a section before the player reaches it.
func prepare(level: int) -> void:
	_forget = FORGET_SECONDS
	var path := _path(level)
	if not _coming.has(path) and ResourceLoader.load_threaded_request(path) == OK:
		_coming[path] = null


## Swaps in the section that holds `level`. The caller makes sure that nothing
## but itself is in view, and stands at the same place in both sections.
func cross(level: int) -> void:
	if crossing or _game.floors.holds(level):
		return
	crossing = true
	while _game.elevator.destination != 0: # An empty cab on its way.
		await get_tree().physics_frame
	prepare(level)
	var path := _path(level)
	while _coming.get(path) == null and _coming.has(path):
		await get_tree().process_frame
	await _game.elevator.record_floor(RECORD_FOR)
	if await _game.floors.load_floor(level, false, true):
		_game.elevator.close_doors()
		_game.elevator.place_at(level)
		_game.floors.announce()
		crossed.emit(level)
	crossing = false


func _process(delta: float) -> void:
	for path: String in _coming.keys():
		if _coming[path] == null and ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_coming[path] = ResourceLoader.load_threaded_get(path)
			if _coming[path] == null:
				_coming.erase(path)
	_forget -= delta
	if _forget < 0.0 and not crossing and not _coming.is_empty() and _coming.values().all(func(scene: Resource) -> bool: return scene != null):
		_coming.clear()


func _path(level: int) -> String:
	var id := String(Building.stop_at(level).floor)
	var lit := Building.lit_path(id)
	return lit if ResourceLoader.exists(lit) else Building.scene_path(id)


func _on_floor_changed() -> void:
	if _game.floors.level > 0:
		set_power(true) # The tower above never stays dark.
	elif _game.floors.level < 0:
		_light_floor()


## Baked light can't be dimmed, so without power the floor lets go of it.
func _light_floor() -> void:
	if _game.floors.floor_root == null or _game.floors.level > 0:
		return
	var on := power()
	var lightmap := _game.floors.floor_root.get_node_or_null(^"../Lightmap") as LightmapGI
	if lightmap != null:
		if not lightmap.has_meta(&"light"):
			lightmap.set_meta(&"light", lightmap.light_data)
		lightmap.light_data = lightmap.get_meta(&"light") if on else null
	for node: Node in _game.floors.floor_root.find_children("*", "Light3D", true, false):
		if node.get_parent().name != &"Lights":
			continue
		var light := node as Light3D
		if not light.has_meta(&"energy"):
			light.set_meta(&"energy", light.light_energy)
		light.light_energy = light.get_meta(&"energy") if on else 0.0
		var panel := light.get_node_or_null(^"Panel") as MeshInstance3D
		if panel != null:
			panel.material_override = null if on else Blocks.material(DARK)
