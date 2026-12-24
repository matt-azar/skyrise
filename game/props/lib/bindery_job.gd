class_name LibBinderyJob
## The book the player is making, and the ones already made. All of it is in
## Lanthorn.memory.bindery, so a half-sewn book waits for its binder:
##
##   book    the one in hand: words, choices, and how far it has come
##   drawer  drafts set aside
##   papers  marbled sheets the player made
##   cards   what hangs on the drying line

## The places a book goes through, in order.
const STAGES: Array[String] = ["write", "set", "print", "fold", "sew", "glue", "boards", "cover", "gild"]
const NEXT: Dictionary[String, String] = {
	"write": "First the words. The typewriter is under the west window.",
	"set": "Next: set the title at the type case.",
	"print": "Next: the iron press.",
	"fold": "Next: fold the sheets, at the long bench under the window.",
	"sew": "Next: the sewing frame, beside you.",
	"glue": "Next: the glue and the nipping press, in the corner.",
	"boards": "Next: cut the boards at the big shears.",
	"cover": "Next: choose its coat at the island bench.",
	"gild": "Next: the gold, at the other end of the bench.",
}
const MOST := 12
const LONGEST := 20000
const DRAFTS := 12
const FRESH: Dictionary[String, Variant] = {
	"title": "", "author": "", "text": "", "stage": "write", "phase": 0, "along": 0.0, "number": 0,
	"face": 0, "ornament": 0, "cloth": 0, "paper": 0, "own_paper": "", "case": "bindery_case_1",
}
## Shelves a book can go to, with what the player reads. Only those that stand are offered.
const SHELVES: Dictionary[String, String] = {
	"bindery_case_1": "Here, with the bindery's own", "hall_west_1": "The Reading Room, among the novels", "hall_east_1": "The Reading Room, among the poets",
	"hall_gallery_west": "The gallery, among the ghosts", "stacks_low_1": "The stacks, with the lives and travels", "children_case_1": "The children's room", "maps_case_1": "The map room", "rare_case_1": "Rare books. Miss Sorrel need not know",
}
## Cloth and leather, by the name on the roll.
const CLOTHS: Array[Array] = [
	["Lapis cloth", "#22355c"], ["Oxblood goatskin", "#5e211c"], ["Verdigris cloth", "#3f6257"], ["Tan calf", "#9a6a3c"], ["Black buckram", "#26241f"], ["Plum cloth", "#4a2a42"],
	["Mustard linen", "#b08a35"], ["Vellum", "#d9ccaa"], ["Moss cloth", "#4d5530"], ["Dove linen", "#8d9396"],
]

static var _said: Dictionary = {}


## Words, quotations and names from data/grand_library/bindery.json.
static func data() -> Dictionary:
	if _said.is_empty():
		_said = JSON.parse_string(FileAccess.get_file_as_string("res://data/grand_library/bindery.json"))
	return _said


static func shop(node: Node) -> Dictionary:
	var library := Lanthorn.of(node)
	if library == null:
		return {}
	var here: Dictionary = library.memory.get_or_add("bindery", {})
	for list: String in ["drawer", "papers", "cards"]:
		here.get_or_add(list, [])
	return here


## The book in hand. Change it freely: it is saved with the library.
static func book(node: Node) -> Dictionary:
	var here := shop(node)
	var job: Dictionary = here.get_or_add("book", {})
	for key: String in FRESH:
		if not job.has(key):
			job[key] = FRESH[key]
	return job


static func stage(node: Node) -> int:
	return maxi(STAGES.find(String(book(node).stage)), 0)


## Moves the book in hand to a stage, from its beginning, and lets the benches know.
static func go(node: Node, to: String) -> void:
	var job := book(node)
	job.stage = to
	job.phase = 0
	job.along = 0.0
	tell(node)


static func tell(node: Node) -> void:
	var library := Lanthorn.of(node)
	if library != null:
		library.tell(&"bindery", {"stage": book(node).stage})


static func has_words(job: Dictionary) -> bool:
	return not (String(job.get("text", "")) + String(job.get("title", ""))).strip_edges().is_empty()


## Puts the book in hand away in the drawer, unless it is empty, and starts another.
static func set_aside(node: Node) -> bool:
	var here := shop(node)
	var job := book(node)
	if has_words(job):
		if (here.drawer as Array).size() >= DRAFTS:
			return false
		(here.drawer as Array).push_front(job)
	here.book = {}
	book(node)
	tell(node)
	return true


## Takes a draft out of the drawer, and puts the one in hand in.
static func take_out(node: Node, index: int) -> void:
	var here := shop(node)
	var list: Array = here.drawer
	if index < 0 or index >= list.size():
		return
	var job := book(node)
	here.book = list[index]
	list.remove_at(index)
	if has_words(job):
		list.push_front(job)
	book(node)
	tell(node)


static func title_of(job: Dictionary) -> String:
	var title := String(job.get("title", "")).strip_edges()
	return title if not title.is_empty() else "Untitled"


## The name to print: what was typed, the one on the reader's ticket, or nobody's.
static func author_of(job: Dictionary) -> String:
	var author := String(job.get("author", "")).strip_edges()
	return author if not author.is_empty() else "A Reader"


## The name on the reader's ticket, if the desk has issued one.
static func reader_name(node: Node) -> String:
	var library := Lanthorn.of(node)
	if library == null:
		return ""
	for key: String in ["name", "ticket_name", "reader"]:
		if library.memory.get(key) is String:
			return library.memory[key]
	var ticket: Variant = library.memory.get("ticket")
	return String((ticket as Dictionary).get("name", "")) if ticket is Dictionary else ""


## Splits typed words into chapters. A line that starts with # begins one. Blank lines
## part paragraphs, and so does every line end where the lines are long. Short lines are verse.
static func chapters(words: String) -> Array:
	var list: Array = []
	var chapter: Dictionary = {"title": "", "paragraphs": []}
	var block: PackedStringArray = []
	for line: String in (words.replace("\r", "") + "\n\n").split("\n"):
		line = line.strip_edges(false, true)
		var heading := line.begins_with("#")
		if not block.is_empty() and (heading or line.strip_edges().is_empty()):
			var long := "".join(block).length() / float(block.size()) > 60.0
			for paragraph: String in (block if long else PackedStringArray(["\n".join(block)])):
				(chapter.paragraphs as Array).append(_clean(paragraph))
			block.clear()
		if heading:
			if not (chapter.paragraphs as Array).is_empty() or not String(chapter.title).is_empty():
				list.append(chapter)
			chapter = {"title": line.lstrip("# ").strip_edges(), "paragraphs": []}
		elif not line.strip_edges().is_empty():
			block.append(line)
	if not (chapter.paragraphs as Array).is_empty() or not String(chapter.title).is_empty():
		list.append(chapter)
	if list.is_empty():
		list.append({"title": "", "paragraphs": ["The rest of this book is blank. It is meant to be."]})
	for one: Dictionary in list:
		if (one.paragraphs as Array).is_empty():
			(one.paragraphs as Array).append("This chapter is not written yet.")
	return list


## Marks that mean something in a printed book lose it, unless they come in pairs.
static func _clean(paragraph: String) -> String:
	if paragraph.count("_") % 2 == 1:
		paragraph = paragraph.replace("_", "")
	return paragraph.replace("*", "·").trim_prefix("!")


## Width, height and thickness for a book of so many letters.
static func measure(job: Dictionary) -> Array:
	return [0.132, 0.2, snappedf(0.016 + 0.026 * clampf(String(job.get("text", "")).length() / float(LONGEST), 0.0, 1.0), 0.001)]


static func cloth(job: Dictionary) -> String:
	return CLOTHS[clampi(int(job.get("cloth", 0)), 0, CLOTHS.size() - 1)][1]


## The paper for its sides and ends: one of Wren's, or the player's own.
static func paper(job: Dictionary) -> String:
	var own := String(job.get("own_paper", ""))
	var stock: Array = data().papers
	return own if not own.is_empty() else String(stock[clampi(int(job.get("paper", 0)), 0, stock.size() - 1)].id)


## The book in hand as LibBooks describes it.
static func entry(node: Node, number := 0) -> Dictionary:
	var job := book(node)
	var title := title_of(job)
	var author := author_of(job)
	return {
		"id": "%s%d" % [LibBooks.OWN, number], "title": title, "author": author, "year": Time.get_date_dict_from_system().year, "mark": "Z %d" % number, "case": String(job.case),
		"kind": "words", "cloth": cloth(job), "size": measure(job), "paper": paper(job), "subjects": ["Books made here"], "source": "Bound in this library",
		"note": "Set, printed, sewn and bound on the premises. The ink is dry. I have checked. P.",
		"text": {"front": [title, "by " + author, "Printed by hand and bound at the Lanthorn Library"], "chapters": chapters(String(job.text))},
		"draft": {"title": job.title, "author": job.author, "text": job.text, "face": job.face, "ornament": job.ornament, "cloth": job.cloth, "paper": job.paper, "own_paper": job.own_paper},
	}


## The lowest number no book of the player's has, or 0 if the shelf is full.
static func free_number(node: Node) -> int:
	var mine := LibBooks.own(node)
	for number: int in range(1, MOST + 1):
		if not mine.has("%s%d" % [LibBooks.OWN, number]):
			return number
	return 0


## Which shelves stand on this floor.
static func shelves(node: Node) -> Array[String]:
	var found: Array[String] = []
	for id: String in SHELVES:
		for shelf: Node in node.get_tree().get_nodes_in_group(&"lib_cases"):
			if (shelf as LibCase).case_id == id:
				found.append(id)
				break
	return found


## The book is finished. Returns its id, or nothing if there are too many.
static func finish(node: Node) -> String:
	var library := Lanthorn.of(node)
	var number := free_number(node)
	if library == null or number == 0:
		return ""
	var made := entry(node, number)
	(library.memory.get_or_add("own_books", {}) as Dictionary)[made.id] = made
	shop(node).book = {}
	node.get_tree().call_group(&"lib_cases", &"refresh")
	library.tell(&"bound", {"id": made.id})
	Lanthorn.stamp(node, "bound")
	tell(node)
	return made.id


## Takes one of the player's books apart. Its words come back to the desk, and what was
## there goes in the drawer. False if the book is out or the drawer full.
static func unbind(node: Node, id: String) -> bool:
	var mine := LibBooks.own(node)
	if not mine.has(id) or LibVolume.is_out(id, node) or not set_aside(node):
		return false
	var job := book(node)
	job.merge(((mine[id] as Dictionary).get("draft", {}) as Dictionary).duplicate(true), true)
	mine.erase(id)
	for kept: Variant in Lanthorn.of(node).memory.values(): # Its ribbon, if it had one.
		if kept is Dictionary and (kept as Dictionary).has(id):
			(kept as Dictionary).erase(id)
	node.get_tree().call_group(&"lib_cases", &"refresh")
	tell(node)
	return true
