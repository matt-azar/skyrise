extends "res://game/props/penthouse/study_typewriter.gd"
## The typewriter of the desk that somebody used. A clean sheet is in it.


func _ready() -> void:
	super()
	_remove_page()
	_feed(false)
