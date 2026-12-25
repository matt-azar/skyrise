extends Node
## Story memory. Holds tagged facts and announces events.
##
## Story content may read and add to this. Nothing in the building may wait on
## it: every floor, elevator stop and activity works with no facts at all. Only the
## finale is an exception, where the player has to finish each level (see Finale).

## Known events: floor_entered, item_read, device_used.
signal event(name: StringName, data: Dictionary)
signal fact_changed(id: String, value: Variant)

var _facts: Dictionary = {}


func put(id: String, value: Variant = true, tags: Array = []) -> void:
	_facts[id] = {"value": value, "tags": tags}
	fact_changed.emit(id, value)


func has(id: String) -> bool:
	return _facts.has(id)


func value(id: String, fallback: Variant = null) -> Variant:
	return _facts[id].value if _facts.has(id) else fallback


func with_tag(tag: String) -> Array[String]:
	var result: Array[String] = []
	for id: String in _facts:
		if tag in _facts[id].tags:
			result.append(id)
	return result


## Announces something the player did and counts it as a fact.
func announce(name_of_event: StringName, subject: String, data: Dictionary = {}) -> void:
	var id := "%s:%s" % [name_of_event, subject]
	put(id, int(value(id, 0)) + 1, [String(name_of_event)])
	var payload := data.duplicate()
	payload["subject"] = subject
	event.emit(name_of_event, payload)


func capture() -> Dictionary:
	return _facts.duplicate(true)


func restore(saved: Dictionary) -> void:
	_facts = saved.duplicate(true)
