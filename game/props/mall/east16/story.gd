extends "res://game/props/mall/east16/book.gd"
## Tells the reader what they have done so far, from the game's own memory.

const COUNTS: Array[String] = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


func pages() -> Dictionary:
	var opened := int(Facts.value("mall_east16.story", 0)) + 1
	Facts.put("mall_east16.story", opened)
	var told: Array = [
		[{"gap": 260}, {"title": "The Story So Far", "center": true, "points": 62}, {"line": true}, {"text": "about the reader", "center": true}],
		_beginning(), _floors(), _things(), _reading(opened), _deeds(),
	]
	return {"name": title, "style": "letter", "size": [0.15, 0.21], "pages": told}


func _beginning() -> Array:
	var now := Time.get_time_dict_from_system()
	var hour := int(now.hour)
	var part := "night" if hour < 5 or hour > 21 else "morning" if hour < 12 else "afternoon" if hour < 18 else "evening"
	return [{"title": "One"}, {"text": "The reader took the elevator to level 16 and came into the bookshop."},
		{"text": "It was %s, about %s, when they opened this book." % [part, _hour(hour, int(now.minute))]}]


func _floors() -> Array:
	var been := PackedStringArray()
	var not_yet := ""
	for stop: Dictionary in Building.stops():
		if Facts.has("floor_entered:%d" % int(stop.level)):
			if not been.has(String(stop.name)):
				been.append(String(stop.name))
		elif not_yet.is_empty():
			not_yet = "level " + String(stop.label)
	var told: Array = [{"title": "Two"}, {"text": "They had already been to %s." % _listed(been, 6)}]
	if not_yet.is_empty():
		told.append({"text": "They had visited every floor in the building."})
	else:
		told.append({"text": "They had not yet been to %s." % not_yet})
	return told


func _things() -> Array:
	var used := Facts.with_tag("device_used")
	if used.is_empty():
		return [{"title": "Three"}, {"text": "They had not used any of the machines in the building."}]
	var best := used[0]
	for id: String in used:
		if int(Facts.value(id, 0)) > int(Facts.value(best, 0)):
			best = id
	var times := int(Facts.value(best, 1))
	return [{"title": "Three"}, {"text": "They had tried %s in the building." % _count(used.size(), "thing")},
		{"text": "They used the %s most often. They used it %s." % [_named(best), "once" if times == 1 else "twice" if times == 2 else _count(times, "time")]}]


func _reading(opened: int) -> Array:
	var read := Facts.with_tag("item_read").size()
	var finished := Facts.with_tag("book_finished").size()
	return [{"title": "Four"}, {"text": "They had read %s." % _count(maxi(read - 1, 0), "document")},
		{"text": "They had finished %s in this shop." % _count(finished, "book")},
		{"text": "They have opened this book %s." % ("once" if opened == 1 else "twice" if opened == 2 else _count(opened, "time"))}]


func _deeds() -> Array:
	var told: Array = [{"title": "Five"}]
	if Facts.has("mall_east16.adopted"):
		told.append({"text": "They adopted %s from the pet shop." % Facts.value("mall_east16.adopted")})
	if Facts.has("mall_east16.tag"):
		told.append({"text": "They had a name tag made. It said %s." % Facts.value("mall_east16.tag")})
	if Facts.has("mall_east16.clocks"):
		told.append({"text": "They changed the time in the clock shop."})
	if Facts.has("mall_east16.watch"):
		told.append({"text": "They mended three clocks and were given a pocket watch."})
	if told.size() == 1:
		told.append({"text": "They had not yet been to the shops on either side."})
	return told


func _hour(hour: int, minute: int) -> String:
	var name_of := COUNTS[(hour + (1 if minute > 44 else 0) + 11) % 12 + 1]
	return ("half past " if minute > 14 and minute < 45 else "") + name_of


func _count(number: int, of: String) -> String:
	return "%s %s%s" % [COUNTS[number] if number < COUNTS.size() else str(number), of, "" if number == 1 else "s"]


func _listed(names: PackedStringArray, most: int) -> String:
	if names.is_empty():
		return "nowhere"
	if names.size() > most:
		return ", ".join(names.slice(0, most)) + " and %s more" % (COUNTS[names.size() - most] if names.size() - most < COUNTS.size() else str(names.size() - most))
	if names.size() == 1:
		return names[0]
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]


## Turns "device_used:14/Generated/Props/SoftServe/Station" into "soft serve".
func _named(id: String) -> String:
	var parts := id.split("/")
	var found := parts[parts.size() - 1]
	var props := parts.find("Props")
	if props >= 0 and props + 1 < parts.size():
		found = parts[props + 1]
	var plain := found.capitalize().to_lower().rstrip("0123456789 ")
	for front: String in ["marginalia ", "secondhand ", "sitstay "]:
		plain = plain.trim_prefix(front)
	return plain if not plain.is_empty() else "door"
