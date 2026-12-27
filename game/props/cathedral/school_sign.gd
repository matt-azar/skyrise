extends Prop
## The words on a board: the choirmasters' names, or the numbers of the hymns. They are in
## data/cathedral/school_words.json. The board is made by tools/cathedral/school_sculpt.py.

@export var sign_id := "honors"


func _ready() -> void:
	var gold := Color("d8b25c")
	for line: Dictionary in (CathedralSchoolKit.words().signs as Dictionary)[sign_id]:
		words(String(line.text), float(line.high), Vector3(float(line.get("x", 0.0)), float(line.y), 0.029 if sign_id == "hymns" else 0.024), Color("e9e2cf") if sign_id == "hymns" else gold, "serif_bold")
