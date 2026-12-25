class_name LibType
## The type the library's books are set in: the faces, what stands in for letters
## a face lacks, and where long words may be parted at the end of a line.
## tools/library/type.py fetched the faces and the rules for parting words.

const HYPHENS := "res://data/grand_library/hyphens.txt"
const FALLBACKS: Array[String] = ["garamond", "serif", "symbols", "symbols_math", "hebrew"]
const SOFT_HYPHEN := "\u00ad"
const JOINER := "\u2060" ## Keeps a dash with the word before it.
const GAP := "\u200b" ## Where a number wider than the page may be parted.
const SHORTEST := 6 ## Shorter words are never parted.
const LONGEST_RULE := 9
## Signs no face has, or that would show as boxes, and what to print instead.
const INSTEAD: Dictionary[String, String] = {"\u00a0": " ", "\u200b": "", "\u200e": "", "\u200f": "", "\ufeff": "", "\u2028": " ", "\t\t": "\t", "\r": "", "\u2003": "  ", "\u2002": " ", "\u2009": " ", "\u202f": " ", "ʺ": "″", "⁂": "* * *", "―": "—", "ﬅ": "st"}

## Held while anything the books share is read or changed, as `LibOpenBook` sets pages on another thread.
static var busy := Mutex.new()

static var _faces: Dictionary[String, FontFile] = {}
static var _fonts: Dictionary[String, Font] = {}
static var _rules: Dictionary[String, PackedInt32Array] = {}
static var _parted: Dictionary[String, String] = {}
static var _long: RegEx
static var _odd: RegEx
static var _endless: RegEx


## A face for the page: "serif", "serif_italic", "garamond"... Its letters may stand
## between two dots of the screen, so that the spaces are even at every size.
static func font(id: String) -> Font:
	busy.lock()
	if not _fonts.has(id):
		var spare: Array[Font] = []
		for other: String in FALLBACKS:
			if other != id:
				spare.append(_face(other))
		if id.ends_with("_italic") and id != "garamond_italic":
			spare.push_front(_face("garamond_italic"))
		var inked := FontVariation.new()
		inked.base_font = _face(id)
		inked.fallbacks = spare
		if id in ["serif", "serif_italic"]: # Old presses pressed harder than screens do.
			inked.variation_embolden = 0.12
		inked.get_rids() # Made now, while no other thread can ask for them.
		_fonts[id] = inked
	var found := _fonts[id]
	busy.unlock()
	return found


## The same with air between its letters.
static func spaced(id: String, air: float) -> Font:
	var key := "%s %d" % [id, roundi(air)]
	busy.lock()
	if not _fonts.has(key):
		var wide := (font(id) as FontVariation).duplicate() as FontVariation
		wide.spacing_glyph = roundi(air)
		wide.get_rids()
		_fonts[key] = wide
	var found := _fonts[key]
	busy.unlock()
	return found


## Capitals the height of small letters. Give it words in small letters.
static func small_capitals() -> Font:
	busy.lock()
	if not _fonts.has("small"):
		var small := (font("garamond") as FontVariation).duplicate() as FontVariation
		small.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("smcp"): 1}
		small.spacing_glyph = 1
		small.get_rids()
		_fonts["small"] = small
	var found := _fonts["small"]
	busy.unlock()
	return found


static func _face(id: String) -> FontFile:
	if not _faces.has(id):
		var face := (load("res://art/fonts/%s.ttf" % id) as FontFile).duplicate() as FontFile
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		face.hinting = TextServer.HINTING_NONE
		face.allow_system_fallback = false
		_faces[id] = face
	return _faces[id]


## Which letters of a text no face can print.
static func missing(text: String) -> String:
	busy.lock()
	if _odd == null:
		_odd = RegEx.create_from_string("[^\\x{0}-\\x{7e}—–‘’“”…éè]")
	var out := ""
	var seen: Dictionary[int, bool] = {}
	for found: RegExMatch in _odd.search_all(text):
		var letter := found.get_string().unicode_at(0)
		if seen.has(letter):
			continue
		seen[letter] = true
		if letter not in [0xad, 0x2060] and not FALLBACKS.any(func(id: String) -> bool: return _face(id).has_char(letter)):
			out += found.get_string()
	busy.unlock()
	return out


## Words as they can be printed.
static func clean(text: String) -> String:
	for odd: String in INSTEAD:
		if odd in text:
			text = text.replace(odd, INSTEAD[odd])
	for letter: String in missing(text):
		text = text.replace(letter, "")
	return text


## Words as they were before `soften`.
static func plain(text: String) -> String:
	return text.replace(SOFT_HYPHEN, "").replace(JOINER, "").replace(GAP, "").replace("\ufffc", "")


## Adds marks where long words may be parted, and keeps dashes with the word before them.
static func soften(text: String) -> String:
	busy.lock()
	var out := _soften(text)
	busy.unlock()
	return out


static func _soften(text: String) -> String:
	if _long == null:
		_long = RegEx.create_from_string("[A-Za-z]{%d,}" % SHORTEST)
	if "—" in text:
		text = text.replace("—", JOINER + "—").replace(" " + JOINER + "—", " —" + JOINER)
	if text.length() > 40:
		if _endless == null:
			_endless = RegEx.create_from_string("\\d{36,}")
		for found: RegExMatch in _endless.search_all(text): # Some puzzles have such numbers.
			var cut := ""
			for i: int in range(0, found.get_string().length(), 6):
				cut += found.get_string().substr(i, 6) + GAP
			text = text.replace(found.get_string(), cut)
	var out := PackedStringArray()
	var from := 0
	for found: RegExMatch in _long.search_all(text):
		var word := found.get_string()
		var parted: String = _parted.get(word, "")
		if parted.is_empty():
			parted = part(word)
			_parted[word] = parted
		if parted.length() > word.length():
			out.append(text.substr(from, found.get_start() - from))
			out.append(parted)
			from = found.get_end()
	if from == 0:
		return text
	out.append(text.substr(from))
	return "".join(out)


## A word with soft hyphens in it, by Liang's rules: every piece of the word that is
## in the list says how good or bad each gap in it is, and the highest number counts.
static func part(word: String) -> String:
	if _rules.is_empty():
		_read_rules()
	var dotted := "." + word.to_lower() + "."
	var many := dotted.length()
	var marks: PackedInt32Array = []
	marks.resize(many + 1)
	for i: int in many - 1:
		for long: int in range(2, mini(LONGEST_RULE, many - i) + 1):
			var rule: PackedInt32Array = _rules.get(dotted.substr(i, long), PackedInt32Array())
			for k: int in range(0, rule.size(), 2):
				if marks[i + rule[k]] < rule[k + 1]:
					marks[i + rule[k]] = rule[k + 1]
	var out := ""
	var from := 0
	for i: int in range(3, word.length() - 2):
		if marks[i + 1] % 2 == 1:
			out += word.substr(from, i - from) + SOFT_HYPHEN
			from = i
	return out + word.substr(from)


static func _read_rules() -> void:
	var whole := FileAccess.get_file_as_string(HYPHENS)
	var halves := whole.split("\n\n")
	for line: String in halves[0].split("\n", false):
		var letters := ""
		var rule: PackedInt32Array = [] # Pairs: which gap, and its number.
		for i: int in line.length():
			var digit := line.unicode_at(i) - 48
			if digit >= 0 and digit <= 9:
				rule.append(letters.length())
				rule.append(digit)
			else:
				letters += line[i]
		_rules[letters] = rule
	for line: String in halves[1].split("\n", false):
		_parted[line.replace("-", "")] = line.replace("-", SOFT_HYPHEN)
