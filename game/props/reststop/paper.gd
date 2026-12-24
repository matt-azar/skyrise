class_name RestStopPaper
extends Document
## A document that may hold pictures, or be written by a script. A page can have
## {"picture": "map.jpg", "at": [64, 90], "wide": 670} in the page's 800 dots,
## from art/textures/reststop.

const PICTURES := "res://art/textures/reststop/"

## Used instead of `text`, in the form of an entry in data/documents.
var made: Dictionary = {}

static var _count := 0


func _ready() -> void:
	if not made.is_empty():
		_count += 1
		(_files.get_or_add("reststop_made", {}) as Dictionary)[str(_count)] = made
		text = "reststop_made/%d" % _count
	super()


func _draw_page() -> void:
	super()
	var sheet := _sheet.get_child(_sheet.get_child_count() - 1)
	for block: Dictionary in data.pages[page]:
		if not block.has("picture"):
			continue
		var image := load(PICTURES + String(block.picture)) as Texture2D
		var cut := AtlasTexture.new()
		cut.atlas = image
		var region: Array = block.get("part", [0, 0, 1, 1])
		cut.region = Rect2(Vector2(region[0], region[1]) * image.get_size(), Vector2(region[2], region[3]) * image.get_size())
		var shown := TextureRect.new()
		shown.texture = cut
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.position = Vector2(block.at[0], block.at[1])
		shown.size = Vector2(block.wide, float(block.wide) * cut.region.size.y / cut.region.size.x)
		sheet.add_child(shown)


func _exit_tree() -> void:
	super()
	if not made.is_empty() and _files.has("reststop_made"):
		(_files["reststop_made"] as Dictionary).erase(text.get_slice("/", 1))
