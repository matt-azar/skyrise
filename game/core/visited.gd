class_name Visited
## Which levels the player has been to. The name of a level is only known from the
## first visit on, so anything that shows one asks here instead of reading it from
## the building's data.

## Stands in for a name beside the level's number.
const UNKNOWN := "· · ·"

## The level whose floor is loaded. It counts as visited before the doors open,
## because its own signs are built then.
static var here := 0


static func has(level: int) -> bool:
	return level == here or Facts.has("floor_entered:%d" % level)


## True once any storey of a floor has been visited.
static func has_floor(floor_id: String) -> bool:
	return Building.storeys(floor_id).any(func(stop: Dictionary) -> bool: return has(int(stop.level)))


## A stop's name for a list that also shows its number.
static func name_of(stop: Dictionary) -> String:
	return String(stop.name) if has(int(stop.level)) else UNKNOWN


## A stop's name where it stands alone: "Arcade", or "Level 12" before the first visit.
static func title_of(stop: Dictionary) -> String:
	return String(stop.name) if has(int(stop.level)) else "Level " + String(stop.label)


## Number and name together: "12  Arcade", or "Level 12".
static func line_of(stop: Dictionary) -> String:
	return "%s  %s" % [stop.label, stop.name] if has(int(stop.level)) else "Level " + String(stop.label)


## Calls `show` now and whenever the player enters a level, for as long as `node` exists.
static func whenever(node: Node, show: Callable) -> void:
	show.call()
	var listen := func(event: StringName, _data: Dictionary) -> void:
		if event == &"floor_entered":
			show.call()
	Facts.event.connect(listen)
	node.tree_exiting.connect(func() -> void: Facts.event.disconnect(listen), CONNECT_ONE_SHOT)
