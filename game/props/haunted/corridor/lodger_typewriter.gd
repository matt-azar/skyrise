extends HotelTypewriter
## Miss Hale's machine, with a letter still in it.

const PAGE: Array[String] = ["Dear Ruth,", "", "I have a room of my own now, with", "a window. The corridor is longer", "than it looks. I start work on", "Broad Street on Monday, at twelve", "dollars a week. Please send my", "gray coat.", "Emma"]


func _ready() -> void:
	super()
	lines = PackedStringArray(PAGE)
	has_paper = true
	_change_sheet()
