extends Node3D
## An examination paper on a desk. One of them is always dated tomorrow.

const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const TOMORROW := "{tomorrow}"

@export var text := ""


func _ready() -> void:
	var date := Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())) + 86400)
	for page: Array in Document.find(text).get("pages", []):
		for block: Dictionary in page:
			for key: String in block:
				if block[key] is String and String(block[key]).contains(TOMORROW):
					block[key] = String(block[key]).replace(TOMORROW, "%s %d" % [MONTHS[int(date.month) - 1], int(date.day)])
	var paper := Document.new()
	paper.name = "Document"
	paper.text = text
	add_child(paper)
