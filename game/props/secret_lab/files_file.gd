class_name LabFilesFile
extends Document
## The Annex's file on the Visitor, typed from what the player really did in this building.
## It never says who the Visitor is.

const ORDER: Array[String] = ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Last"]


func _ready() -> void:
	super()
	FloorManager.when_complete(write) # What was saved is back by then.


func use(by: Player) -> void:
	page = 0
	write()
	super(by)


## Types the pages again, up to this moment.
func write() -> void:
	data = data.duplicate(true)
	data["pages"] = pages(SecretLab.of(self))
	_draw_page()


static func pages(lab: SecretLab) -> Array:
	var stamps: Array = lab.stamps() if lab != null else []
	var made: Array = [_cover(), _arrivals(), _conduct(), _annex(stamps), _findings(stamps)]
	return made


static func _cover() -> Array:
	return [{"small": "COPY 1 OF 1", "center": true}, {"gap": 90}, {"title": "THE VISITOR", "center": true}, {"line": true},
		{"text": "File 47-001-V", "center": true}, {"gap": 40}, {"stamp": "HERE", "points": 110}, {"gap": 40},
		{"small": "Opened July 19, 1947. Kept up to date.", "center": true}, {"hand": "By whom? We all went home. A.T.", "points": 40, "center": true}]


static func _arrivals() -> Array:
	var visits: Dictionary[String, int] = {}
	var first := ""
	var total := 0
	for id: String in Facts.with_tag("floor_entered"):
		var stop := Building.stop_at(int(id.get_slice(":", 1)))
		if stop.is_empty():
			continue
		var place := String(stop.name)
		var times := int(Facts.value(id, 0))
		if first.is_empty():
			first = place
		visits[place] = visits.get(place, 0) + times
		total += times
	var most := ""
	for place: String in visits:
		if most.is_empty() or visits[place] > visits[most]:
			most = place
	var said: Array = [{"title": "1. MOVEMENTS"}]
	if total == 0:
		said.append({"text": "None recorded. It was simply here."})
		return said
	said.append({"text": "The Visitor was first seen at: %s." % first})
	said.append({"text": "It has got off the elevator %s, at %s." % [_times(total), "one place" if visits.size() == 1 else "%d places" % visits.size()]})
	if visits[most] > 1:
		said.append({"text": "It keeps going back to: %s. %s. We don't know what it sees in it." % [most, _times(visits[most]).capitalize()]})
	said.append({"text": "It knows the number for this floor. Nobody gave it to it." })
	said.append({"hand": "It always takes the elevator. It could do better. E.C.", "points": 42})
	return said


static func _conduct() -> Array:
	var uses := 0
	var things := 0
	var most := ""
	var best := 0
	var meals := 0
	for id: String in Facts.with_tag("device_used"):
		var what := id.get_slice(":", 1)
		var times := int(Facts.value(id, 0))
		uses += times
		if what in ["ate", "drank"]:
			meals += times
			continue
		things += 1
		if times > best:
			best = times
			most = _name_of(what)
	var pages_read := 0
	for id: String in Facts.with_tag("item_read"):
		pages_read += int(Facts.value(id, 0))
	var said: Array = [{"title": "2. CONDUCT"}]
	said.append({"text": "It has picked up, sat on or switched on %s." % _count(things, "different thing", "It touches nothing.")})
	if best > 1:
		said.append({"text": "Its favorite: %s, %s." % [most, _times(best)]})
	said.append({"text": "It has read %s. It turns the pages with care." % _count(pages_read, "paper", "")})
	said.append({"text": "It has been given nothing to eat." if meals == 0 else "It has eaten or drunk %s. It did not ask what it was." % _times(meals)})
	said.append({"text": "It broke nothing that did not want to be broken."})
	return said


static func _annex(stamps: Array) -> Array:
	var said: Array = [{"title": "3. AT THE ANNEX"}, {"small": "In the order it chose."}]
	for i: int in stamps.size():
		said.append({"text": "%s. %s" % [ORDER[mini(i, 7)], String(SecretLab.STAMPS.get(stamps[i], ""))], "points": 27})
	if stamps.is_empty():
		said.append({"text": "Nothing yet. No hurry."})
	return said


static func _findings(stamps: Array) -> Array:
	var said: Array = [{"title": "4. FINDINGS"}, {"text": "a. It has good manners."}, {"text": "b. It came back on foot, as it left."}, {"text": "c. The seat was still warm."}]
	if not stamps.is_empty() and stamps[0] == "flight":
		said.append({"text": "d. It went to the Article before anything else. Of course it did."})
	else:
		said.append({"text": "d. It looked at everything else first. We would have, too."})
	said.append({"line": true})
	said.append({"text": "Recommended: that it be left alone, and the light left on."})
	said.append({"hand": "There is nothing you need to sign. The key is yours. It always was. Amos", "points": 44})
	return said


static func _times(count: int) -> String:
	return "once" if count == 1 else "twice" if count == 2 else "%d times" % count


static func _count(count: int, thing: String, none: String) -> String:
	return "no %ss" % thing if count == 0 else "one " + thing if count == 1 else "%d %ss" % [count, thing]


## "51/Generated/Props/FilesProjector/Station" is a projector.
static func _name_of(key: String) -> String:
	var parts := Array(key.split("/")).filter(func(part: String) -> bool: return part not in ["Station", "Generated", "Props", "Seat", "Seats"] and not part.is_valid_int())
	var words := String(parts[-1] if not parts.is_empty() else key).to_snake_case().replace("_", " ").strip_edges()
	var kept: Array = Array(words.split(" ", false)).filter(func(word: String) -> bool: return not word.is_valid_int())
	return "the " + " ".join(PackedStringArray(kept)) if not kept.is_empty() else "something small"
