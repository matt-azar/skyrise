class_name RestDiningMenu
extends Document
## A menu card. It carries whatever title and motto the office has printed last.

func _ready() -> void:
	super()
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	restaurant.restored.connect(refresh)
	restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"menu":
			refresh())
	refresh()


func refresh() -> void:
	var restaurant := Personne.of(self)
	var printed: Dictionary = restaurant.memory.get("menu", {}) if restaurant != null else {}
	data = Document.find(text).duplicate(true)
	var blocks: Array = data.pages[0]
	if not String(printed.get("title", "")).is_empty():
		blocks[0]["title"] = String(printed.title)
	if not String(printed.get("motto", "")).is_empty():
		blocks[1]["small"] = String(printed.motto)
	_draw_page()
