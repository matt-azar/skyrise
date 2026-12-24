class_name Garden
extends Node
## What the whole greenhouse shares: how often the player came, how much has
## grown, and the settings of the lamps, mist and night. It is kept in the save.
##
##   var garden := Garden.of(self)        # From _ready() on.
##   garden.changed.connect(...)          # Called with the key that changed.
##   garden.put(&"night", true)
##
## Keys: night (bool), mist (bool), lamp ("white", "red", "blue" or "off"),
## fountain (bool), watered (int, plants watered so far). Props may add their
## own, starting with their name.

signal changed(key: StringName)

const SECTION := "greenhouse"
const GROUP := &"greenhouse_garden"
## Growth that one visit and one minute spent here are worth.
const VISIT := 1.0
const MINUTE := 0.2

## Counts from 1.
var visits := 0


## The garden of the floor that holds a node.
static func of(from: Node) -> Garden:
	var floors := FloorManager.containing(from)
	var home: Node = floors.floor_root if floors != null else from.get_tree().root
	if home.has_meta(&"garden"):
		return home.get_meta(&"garden") as Garden
	var found := Garden.new()
	found.name = "Garden"
	home.set_meta(&"garden", found)
	found._arrive()
	FloorManager.when_complete(home.add_child.bind(found)) # The floor may still be setting up.
	return found


func _arrive() -> void:
	add_to_group(GROUP)
	visits = int(value(&"visits", 0)) + 1
	_kept()["visits"] = visits
	_kept()["clock"] = clock() + VISIT


func _process(delta: float) -> void:
	_kept()["clock"] = clock() + delta / 60.0 * MINUTE


func value(key: StringName, fallback: Variant = null) -> Variant:
	return _kept().get(String(key), fallback)


func put(key: StringName, new_value: Variant) -> void:
	if value(key) == new_value:
		return
	_kept()[String(key)] = new_value
	changed.emit(key)


## Time as plants feel it. One visit is worth 1, and so are five minutes here.
func clock() -> float:
	return float(value(&"clock", 0.0))


func _kept() -> Dictionary:
	return Save.section("stations").get_or_add(SECTION, {})
