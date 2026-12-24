extends "res://game/props/mall/east16/book.gd"
## Tells the reader what they have done so far, from the game's own memory.
## Nothing explains how it knows, or why the ladder moves at the end.

const COUNTS: Array[String] = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


func pages() -> Dictionary:
	var opened := int(Facts.value("mall_east16.story", 0)) + 1
	Facts.put("mall_east16.story", opened)
	var told: Array = [
		[{"gap": 260}, {"title": "The Story So Far", "center": true, "points": 62}, {"line": true}, {"text": "about the reader", "center": true}],
		_beginning(), _floors(), _things(), _reading(opened), _deeds(),
		[{"title": "The Last Page"}, {"text": "Then the reader came to the last page, and read it slowly, having noticed who it was about."},
			{"text": "It was very quiet in the shop. Every other book was closed."}, {"text": "Behind them, the ladder moved."}],
		[{"gap": 420}, {"hand": "It did, you know.", "color": "a83234", "center": true, "points": 54}],
	]
	return {"name": title, "style": "letter", "size": [0.15, 0.21], "pages": told}


func _turned() -> void:
	super()
	if spread.place == spread.last():
		get_tree().call_group(&"mall_ladder", &"wander", global_position)


func _beginning() -> Array:
	var now := Time.get_time_dict_from_system()
	var hour := int(now.hour)
	var part := "night" if hour < 5 or hour > 21 else "morning" if hour < 12 else "afternoon" if hour < 18 else "evening"
	return [{"title": "One"}, {"text": "The reader came up in the elevator, as readers do. It was %s, about %s. The doors opened on nobody." % [part, _hour(hour, int(now.minute))]},
		{"text": "They stood for a moment, listening. Then they went to see if anything was open."}, {"text": "Everything was."}]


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
		told.append({"text": "There was nowhere left that they had not been, and the building began to wonder what to do with them."})
	else:
		told.append({"text": "They had not yet been to %s. It had been noticed." % not_yet})
	return told


func _things() -> Array:
	var used := Facts.with_tag("device_used")
	if used.is_empty():
		return [{"title": "Three"}, {"text": "They touched nothing at all. This made the furniture nervous."}]
	var best := used[0]
	for id: String in used:
		if int(Facts.value(id, 0)) > int(Facts.value(best, 0)):
			best = id
	var times := int(Facts.value(best, 1))
	return [{"title": "Three"}, {"text": "They tried %s, to see if they worked. They all worked." % _count(used.size(), "thing")},
		{"text": "They were fondest of the %s, and used it %s. It would like them to come back." % [_named(best), "once" if times == 1 else "twice" if times == 2 else _count(times, "time")]}]


func _reading(opened: int) -> Array:
	var read := Facts.with_tag("item_read").size()
	var finished := Facts.with_tag("book_finished").size()
	return [{"title": "Four"}, {"text": "They read %s that had been left for somebody else." % _count(maxi(read - 1, 0), "thing")},
		{"text": "They finished %s in this shop, and put %s back more or less where they found it." % [_count(finished, "book"), "it" if finished == 1 else "each"]},
		{"text": "They have opened this one %s. It changes a little each time, to be polite." % ("once" if opened == 1 else "twice" if opened == 2 else _count(opened, "time"))}]


func _deeds() -> Array:
	var told: Array = [{"title": "Five"}]
	if Facts.has("mall_east16.adopted"):
		told.append({"text": "They adopted %s, whom they have not seen. The feeling is not mutual." % Facts.value("mall_east16.adopted")})
	if Facts.has("mall_east16.tag"):
		told.append({"text": "They had a tag made. It said %s. Somebody was very pleased." % Facts.value("mall_east16.tag")})
	if Facts.has("mall_east16.clocks"):
		told.append({"text": "They changed the time next door, and for a while it was."})
	if Facts.has("mall_east16.watch"):
		told.append({"text": "They mended three clocks and were given a watch, by whom they did not ask."})
	if told.size() == 1:
		told.append({"text": "There were shops on either side. They had not touched the clocks yet, or fed the fish, or thrown the ball."})
		told.append({"text": "This page has been left a little blank."})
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
