class_name Office80Records
## What the archive holds: the index cards in the oak cabinet and the folders in
## every box. The written ones are in data/office80/archive.json. The rest are
## made up from its lists of names, the same way every time.

const FILE := "res://data/office80/archive.json"
const DOCUMENTS := "office80_archive/"
const DRAWERS := 48
const PER_DRAWER := 13
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWX"
const AISLES := 8
const BAYS := 12 # Files are kept in bays A to L of each aisle.
const TODAY := "October 17, 1986"

static var _data: Dictionary = {}
static var _cards: Array[Dictionary] = []
static var _by_code: Dictionary[String, Array] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(FILE)
	return _data


## Splits "4-C-12" into aisle 4, bay 2 and box 12. Anything else gives zeros.
static func parse(code: String) -> Vector3i:
	var parts := code.split("-")
	if parts.size() != 3 or parts[1].length() != 1:
		return Vector3i.ZERO
	return Vector3i(parts[0].to_int(), LETTERS.find(parts[1]), parts[2].to_int())


static func code_of(aisle: int, bay: int, number: int) -> String:
	return "%d-%s-%d" % [aisle, LETTERS[clampi(bay, 0, LETTERS.length() - 1)], number]


## Boxes somebody wrote something for, in one unit of six bays, as [bay, number].
static func written_slots(aisle: int, first_bay: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for code: String in data().boxes:
		var place := parse(code)
		if place.x == aisle and place.y >= first_bay and place.y < first_bay + 2 * Office80Goods.BAYS:
			found.append(Vector2i(place.y - first_bay, place.z))
	return found


## Every card in order, without those in the last drawer.
static func cards() -> Array[Dictionary]:
	if not _cards.is_empty():
		return _cards
	var written: Array = data().cards
	for card: Dictionary in written:
		_cards.append(card)
	var words: Dictionary = data().words
	var dice := RandomNumberGenerator.new()
	dice.seed = 26_0417
	var last: Array = words.last
	var wanted := (DRAWERS - 1) * PER_DRAWER - written.size()
	for i: int in wanted:
		var card := {
			"name": "%s, %s %s." % [last[i % last.size()], _pick(words.first, dice), char(65 + dice.randi() % 25)],
			"born": "%s %d, %d" % [_pick(words.months, dice), dice.randi_range(1, 28), dice.randi_range(1889, 1958)],
			"typed": "%d-%d-%d" % [dice.randi_range(1, 12), dice.randi_range(1, 28), dice.randi_range(51, 85)],
			"policy": "%d-%04d" % [dice.randi_range(11, 25), dice.randi_range(100, 9899)],
			"kind": _pick(words.kinds, dice), "sum": _dollars(dice.randi_range(5, 480) * 100),
			"file": _some_box(dice), "lines": [_pick(words.remarks, dice)],
		}
		if dice.randf() < 0.3:
			card["hand"] = _pick(words.notes, dice)
		if dice.randf() < 0.18:
			card["stamp"] = _pick(words.stamps, dice)
		_cards.append(card)
	_cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _key(a.name) < _key(b.name))
	for card: Dictionary in _cards:
		if card.has("file"):
			if not _by_code.has(card.file):
				_by_code[card.file] = []
			_by_code[card.file].append(card)
	return _cards


## The cards in one drawer. The last drawer has a list of its own.
static func drawer(number: int) -> Array[Dictionary]:
	if number == DRAWERS - 1:
		var found: Array[Dictionary] = []
		found.assign(data().later)
		return found
	return cards().slice(number * PER_DRAWER, (number + 1) * PER_DRAWER)


static func drawer_label(number: int) -> String:
	if number == DRAWERS - 1:
		return ""
	var inside := drawer(number)
	return "%s - %s" % [_short(inside[0].name), _short(inside[-1].name)]


## The first card at or after some typed letters, as [drawer, card].
static func find(start: String) -> Vector2i:
	var wanted := _key(start)
	var all := cards()
	for i: int in all.size():
		if _key(all[i].name) >= wanted:
			return Vector2i(i / PER_DRAWER, i % PER_DRAWER)
	return Vector2i(DRAWERS - 2, PER_DRAWER - 1)


## Where a cross-reference leads, or -1, -1.
static func find_exactly(title: String) -> Vector2i:
	var place := find(title)
	return place if drawer(place.x)[place.y].name == title else -Vector2i.ONE


## What is in a box: a list of {tab, sheet} and for a few, more. Every box holds
## something, and those on a card hold what the card says.
static func folders(code: String) -> Array[Dictionary]:
	cards()
	var found: Array[Dictionary] = []
	var written: Dictionary = data().boxes.get(code, {})
	for folder: Dictionary in written.get("folders", []):
		var made := folder.duplicate()
		if folder.has("doc"):
			made["sheet"] = Document.find(DOCUMENTS + String(folder.doc))
		found.append(made)
	if written.get("alone", false):
		return found
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(code)
	for card: Dictionary in _by_code.get(code, []):
		if card.has("born"): # Written cards already have a written folder.
			found.append({"tab": card.name, "sheet": _policy_sheet(card, dice)})
	var words: Dictionary = data().words
	while found.size() < 4 + absi(hash(code + "n")) % 3:
		var who := "%s, %s" % [_pick(words.last, dice), _pick(words.first, dice)]
		found.append({"tab": who, "sheet": _routine_sheet(who, code, dice)})
	return found


## The slip left where a paper was taken from.
static func out_slip(tab: String, code: String) -> Dictionary:
	return {"name": "out slip", "style": "typed", "size": [0.2, 0.14], "paper": "d9a48f", "pages": [[
		{"title": "OUT", "center": true}, {"line": true},
		{"columns": [["File", tab.left(24)], ["Box", code], ["On loan to", "YOU"], ["Date", TODAY], ["Returned", ""]]},
	]]}


static func call_slip(card: Dictionary) -> Dictionary:
	var rows := [["Name", String(card.name).left(26)]]
	if card.has("file"):
		var place := parse(card.file)
		rows.append_array([["File", card.file], ["Aisle", str(place.x)], ["Bay", LETTERS[place.y]], ["Box", str(place.z)]])
	elif card.has("see"):
		rows.append(["See", card.see])
	return {"name": "call slip", "style": "typed", "size": [0.12, 0.13], "paper": "e9dfb4", "pages": [[
		{"title": "Call Slip", "center": true, "points": 48}, {"line": true},
		{"columns": rows, "points": 38}, {"gap": 8}, {"small": "Return to W. Pruitt, Records, ext. 114."},
	]]}


## A page out of a ledger that stands on a shelf.
static func ledger_sheet(code: String) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(code + "ledger")
	var words: Dictionary = data().words
	var year := dice.randi_range(1931, 1985)
	var rows := [["Date", "Received from", "Amount"]]
	var total := 0
	for i: int in 13:
		var amount := dice.randi_range(180, 9900)
		total += amount
		rows.append(["%d/%d" % [i % 12 + 1, dice.randi_range(1, 28)], "%s, %s." % [_pick(words.last, dice), char(65 + dice.randi() % 25)], "%.2f" % (amount / 100.0)])
	rows[-1][1] = "26-0417"
	return {"name": "ledger page", "style": "typed", "size": [0.21, 0.28], "paper": "dfe3cc", "pages": [[
		{"title": "Premiums, %d" % year, "points": 44}, {"small": "Folio %d" % dice.randi_range(12, 390)}, {"line": true},
		{"columns": rows, "points": 27}, {"line": true}, {"columns": [["Carried forward", "%.2f" % (total / 100.0)]], "points": 27},
		{"hand": _pick(words.ledger_notes, dice), "points": 44},
	]]}


static func _policy_sheet(card: Dictionary, dice: RandomNumberGenerator) -> Dictionary:
	var words: Dictionary = data().words
	return {"name": "policy record", "style": "typed", "size": [0.21, 0.28], "pages": [[
		{"small": "VESPER MUTUAL ASSURANCE CO.     RECORDS DIVISION"}, {"title": card.name, "points": 44}, {"line": true},
		{"columns": [["Policy", card.policy], ["Class", card.kind], ["Sum assured", card.sum], ["Date of birth", card.born], ["Risk", _pick(words.risks, dice)], ["File", card.file]]},
		{"gap": 10}, {"text": card.lines[0]}, {"text": _pick(words.outcomes, dice)}, {"gap": 6}, {"hand": _pick(words.notes, dice)},
	]]}


static func _routine_sheet(who: String, code: String, dice: RandomNumberGenerator) -> Dictionary:
	var words: Dictionary = data().words
	return {"name": "claim form", "style": "typed", "size": [0.21, 0.28], "paper": _pick(["ece6d4", "e8dcc0", "e4e3d2", "ecd9cf"], dice), "pages": [[
		{"small": "FORM 12: NOTICE OF LOSS"}, {"title": who, "points": 44}, {"line": true},
		{"columns": [["Claim no.", "%d-%05d" % [dice.randi_range(31, 86), dice.randi_range(100, 99000)]], ["Box", code], ["Item", _pick(words.items, dice)], ["Value", "$%d.%02d" % [dice.randi_range(2, 900), dice.randi_range(0, 99)]]]},
		{"gap": 10}, {"text": "How lost: " + _pick(words.causes, dice)}, {"text": "Adjuster: " + _pick(words.outcomes, dice)}, {"gap": 8},
		{"stamp": _pick(words.stamps, dice), "points": 54},
	]]}


## A slot that holds a box, on some unit whose bays start at A or G.
static func _some_box(dice: RandomNumberGenerator) -> String:
	while true:
		var aisle := dice.randi_range(1, AISLES)
		var bay := dice.randi() % BAYS
		var number := dice.randi_range(1, Office80Goods.BOXES)
		var first := bay / 6 * 6
		var code := code_of(aisle, bay, number)
		if Office80Goods.kind_at(Office80Goods.variant_at(aisle, first), bay - first, number) == Office80Goods.Kind.BOX \
				and not data().boxes.has(code):
			return code
	return ""


static func _pick(from: Array, dice: RandomNumberGenerator) -> String:
	return from[dice.randi() % from.size()]


static func _dollars(amount: int) -> String:
	return "$%d,%03d" % [amount / 1000, amount % 1000] if amount >= 1000 else "$%d" % amount


static func _key(title: String) -> String:
	return title.to_upper().replace(",", "").replace(".", "").replace("'", "")


static func _short(title: String) -> String:
	return title.replace("'", "").left(3).capitalize()
