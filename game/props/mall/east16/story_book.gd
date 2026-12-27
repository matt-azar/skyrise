extends Prop
## A book on a stand about whoever is reading it.

const Book := preload("res://game/props/mall/east16/story.gd")


func _ready() -> void:
	var book := Book.new()
	book.name = "Story"
	book.position = Vector3(0, 1.061, 0.094) # Flat on the slope, against its lip.
	book.rotation_degrees.x = -62.0
	book.set_up("mall_east16/story", "The Story So Far", Vector3(0.36, 0.26, 0.14))
	add_child(book)
	var shown := pivot(book.position)
	shown.basis = book.basis
	rounded(Vector3(0.17, 0.225, 0.03), 0.004, Vector3.ZERO, "#7a2a3c r0.5", shown)
	box(Vector3(0.166, 0.215, 0.022), Vector3(0.004, 0, 0), "#e4d8bc r0.9", shown)
	words("THE STORY\nSO FAR", 0.021, Vector3(0, 0.03, 0.0165), Color("f0c878"), "deco", shown)
	words("new edition", 0.013, Vector3(0, -0.075, 0.0165), Color("f0c878"), "script", shown)
	book.taken.connect(func(gone: bool) -> void: shown.visible = not gone)
