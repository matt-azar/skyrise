class_name WaitingRecord
extends Prop
## The file on the player. Everything in it is true.

const ROWS := 13


func _ready() -> void:
	part(WaitingKit.join([[Blocks.box_mesh(Vector3(0.24, 0.02, 0.32), "#c9a468 r0.85"), WaitingKit.at(0, 0.01, 0, Vector3(0, 0.12, 0))],
		[Blocks.box_mesh(Vector3(0.21, 0.004, 0.3), WaitingKit.PAPER), WaitingKit.at(0.004, 0.0215, 0.004, Vector3(0, 0.1, 0))]]), Vector3.ZERO)
	var label := words("VISITOR", 0.03, Vector3(0, 0.0245, 0), Color("a8362b"), "sign")
	label.rotation = Vector3(-PI / 2.0, 0.1, 0)
	handle("Read the file on you", Vector3(0.3, 0.12, 0.38), Vector3(0, 0.05, 0), func(player: Player) -> void:
		var pages := make_pages(WaitingBureau.of(self))
		fact("waiting_record")
		WaitingReader.open(player, 0, func() -> int: return pages.size(), func(page: int) -> Control:
			return DocumentPage.new({"style": "typed", "size": [0.21, 0.297], "pages": pages}, page)))


static func _counts(event: String) -> Array[Array]:
	var found: Array[Array] = []
	for id: String in Facts.with_tag(event):
		found.append([id.trim_prefix(event + ":"), int(Facts.value(id, 0))])
	return found


## "12/Generated/Props/ArcadeMothHour/Station" is "Arcade Moth Hour, 12".
static func plain_name(key: String) -> String:
	var level := key.get_slice("/", 0)
	var pieces := key.split("/")
	var last := pieces[-1]
	for i: int in range(pieces.size() - 1, -1, -1):
		last = pieces[i]
		if last not in ["Station", "Document", "Node", "Seat1"] and not last.begins_with("@"):
			break
	var name_of := last.capitalize()
	return "%s, %s" % [name_of.left(26), level] if level.is_valid_int() and pieces.size() > 1 else name_of.left(30)


static func make_pages(bureau: WaitingBureau) -> Array:
	var memory: Dictionary = bureau.memory if bureau != null else {}
	var called := String(memory.get("name", Facts.value("lobby.signed_as", "")))
	var levels := _counts("floor_entered")
	levels.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var used := _counts("device_used")
	var read := _counts("item_read")
	var rides := 0
	for level: Array in levels:
		rides += level[1]
	var matter := String(memory.get("matter", ""))
	var pages: Array = [[
		{"title": "File: Visitor"}, {"line": true},
		{"columns": [["Name", called if not called.is_empty() else "Hasn't said"], ["Height", String(memory.get("height", "Not taken"))], ["Visits here", str(int(memory.get("visits", 1)))],
			["Chairs tried", str(int(memory.get("sat", 0)))], ["Floors seen", "%d of %d" % [levels.size(), Building.stops().size()]], ["Arrivals", str(rides)], ["Things used", str(used.size())], ["Things read", str(read.size())]]},
		{"gap": 16}, {"text": "Matter: " + (matter if matter not in ["", "-"] else "not stated")},
		{"gap": 8}, {"hand": _remark(levels)},
	]]
	var rows: Array = [["Floor", "Seen"]]
	for level: Array in levels:
		var stop := Building.stop_at(int(level[0]))
		if stop.is_empty():
			continue
		rows.append(["%s  %s" % [stop.label, String(stop.name).left(26)], str(level[1])])
	_add_table(pages, "Where", rows)
	used.append_array(read)
	used.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	rows = [["What, and which floor", "Times"]]
	for thing: Array in used.slice(0, ROWS * 2 - 2):
		rows.append([plain_name(thing[0]), str(thing[1])])
	_add_table(pages, "What", rows)
	pages.append([{"title": "Remarks"}, {"line": true}, {"text": "Walks when nobody is about. Reads things. Tries the handles, and closes most of what was closed."}, {"text": "Hasn't asked anyone what this place is."}, {"gap": 14}, {"hand": "Neither have we."}, {"gap": 40}, {"small": "This file is kept because you came. It isn't for anything."}])
	return pages


static func _add_table(pages: Array, title: String, rows: Array) -> void:
	var head: Array = rows[0]
	for start: int in range(1, maxi(rows.size(), 2), ROWS):
		pages.append([{"title": title if start == 1 else title + ", cont."}, {"line": true}, {"columns": [head] + rows.slice(start, start + ROWS), "points": 27}])


## A floor they haven't seen, recommended.
static func _remark(levels: Array[Array]) -> String:
	var seen := levels.map(func(level: Array) -> int: return int(level[0]))
	var missing: Array[Dictionary] = []
	for stop: Dictionary in Building.stops():
		if int(stop.level) not in seen and int(stop.get("storey", 0)) == 0:
			missing.append(stop)
	if missing.is_empty():
		return "Has been everywhere. Came back here."
	var one := missing[levels.size() % missing.size()]
	return "Hasn't been to level %s yet. I think they'd like it." % one.label
