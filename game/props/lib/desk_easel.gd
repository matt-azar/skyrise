class_name LibDeskEasel
extends LibDeskProp
## A brass easel for one book, empty until The Lanthorn Book comes home.

var _book: Node3D


func _ready() -> void:
	add_to_group(&"lib_desk_easel")
	live(func() -> String: return "Look at The Lanthorn Book" if _book != null else "Look at the easel", Vector3(0.24, 0.3, 0.2), Vector3(0, 0.15, 0), _look)
	FloorManager.when_complete(refresh)


## True once the overdue book has been given back.
func is_home() -> bool:
	var library := Lanthorn.of(self)
	return library != null and bool(library.memory.get("overdue_back", false))


func refresh() -> void:
	if is_home() == (_book != null) or not is_inside_tree():
		return
	if _book != null:
		_book.queue_free()
		_book = null
		return
	_book = make_book()
	_book.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38)), Vector3(0, 0.112, -0.008))
	add_child(_book)
	Blocks.light_from_probes(_book)


func _look(_player: Player) -> void:
	if _book != null:
		Captions.say(self, "The Lanthorn Book. Back since you brought it. Due: never again.", 4.0)
	else:
		Captions.say(self, "An easel for one book. The brass is worn to the shape of it.", 3.5)


static func make_book() -> Node3D:
	return LibVolume.build({"id": "lanthorn_book", "title": "The Lanthorn Book", "cloth": "#22355c", "size": [0.16, 0.22, 0.034], "mark": ""})
