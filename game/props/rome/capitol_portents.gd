class_name RomeCapitolPortents
extends RomeCapitolBook
## A small book of the wonders Casca saw in the streets the night before. Each page has
## his words and a hint, and is drawn in once the player has met the thing itself.

const PAGES: Array[Array] = [
	["thunder", "A Tempest", "But never till tonight, never till now,\nDid I go through a tempest dropping fire.", "Not yet seen. Let the sky in, and stand under it."],
	["lion", "A Lion", "Against the Capitol I met a lion,\nWho glared upon me, and went surly by,\nWithout annoying me.", "Not yet seen. It keeps to the ends of the benches, and does not keep still."],
	["hand", "A Hand", "Which did flame and burn\nLike twenty torches join’d, and yet his hand,\nNot sensible of fire remain’d unscorch’d.", "Not yet seen. It is by Pompey, and wants lighting."],
	["men", "Men in Fire", "Men, all in fire, walk up and down the streets.", "Not yet seen. Light the lantern, and wait."],
	["owl", "The Bird of Night", "And yesterday the bird of night did sit,\nEven at noonday upon the marketplace,\nHooting and shrieking.", "Not yet seen. It has to be noon. The clock can be spoken to."],
]


func use(by: Player) -> void:
	if player == null:
		_write()
	super(by)


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what == &"portent":
		_write()


func _write() -> void:
	var seen := RomeCapitol.seen(self)
	var made: Array = []
	for entry: Array in PAGES:
		var blocks: Array = [{"title": entry[1], "center": true, "points": 58}, {"line": true}, {"text": entry[2], "center": true, "points": 34}]
		blocks.append({"picture": entry[0]} if seen.has(entry[0]) else {"missing": entry[3]})
		made.append(blocks)
	var count := PAGES.filter(func(entry: Array) -> bool: return seen.has(entry[0])).size()
	var last: Array = [{"gap": 90}, {"title": "%d of %d" % [count, PAGES.size()], "center": true, "points": 58}, {"line": true}, {"gap": 20}]
	if count == PAGES.size():
		last.append_array([{"text": "Indeed, it is a strange-disposed time.\nBut men may construe things after their fashion,\nClean from the purpose of the things themselves.", "center": true, "points": 36}, {"gap": 40}, {"hand": "All seen by one person. It proves nothing. Best not to go out.", "center": true, "points": 52, "color": "5b2119"}])
	else:
		last.append({"hand": "When these prodigies do so conjointly meet, write them down.", "center": true, "points": 52, "color": "5b2119"})
	made.append(last)
	data.pages = made
	page = clampi(page, 0, made.size() - 1)
	_draw_page()


## The pictures are not something a page of words can hold.
func _draw_page() -> void:
	super()
	var blocks: Array = data.pages[page]
	var sheet := _sheet.get_child(_sheet.get_child_count() - 1) as DocumentPage
	var last: Dictionary = blocks[-1]
	if last.has("picture"):
		var picture := TextureRect.new()
		picture.texture = load(RomeCapitol.ART + "portent_%s.png" % last.picture) as Texture2D
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.position = Vector2(90, 420)
		picture.size = Vector2(620, 620)
		sheet.add_child(picture)
	elif last.has("missing"):
		var frame := ReferenceRect.new()
		frame.editor_only = false
		frame.border_color = Color(0.3, 0.2, 0.15, 0.35)
		frame.border_width = 3.0
		frame.position = Vector2(150, 480)
		frame.size = Vector2(500, 460)
		sheet.add_child(frame)
		var words := Label.new()
		words.text = last.missing
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.position = Vector2(190, 480)
		words.size = Vector2(420, 460)
		Lettering.apply(words, "hand", 50, Color("6b5a48"))
		sheet.add_child(words)
