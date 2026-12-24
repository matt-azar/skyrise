extends Prop
## The motel's guest register. Nobody has checked out.

const GUESTS: Array[Array] = [["R. Pruitt", "103", "one night"], ["The Dolans (4)", "203", "one night"], ["L. Marsh", "205", "one night"], ["same", "205", "one night"], ["(smudged)", "204", "until it's light"]]

var signed_name := ""

var _writing: RestStopWriting


func _ready() -> void:
	remember()
	_writing = RestStopWriting.new()
	_writing.name = "Writing"
	_writing.prompt = "Sign the register"
	_writing.longest = 18
	_writing.shape = Vector2(0.34, 0.26)
	_writing.page = _page
	_writing.position = Vector3(0, 0.028, 0)
	add_child(_writing)
	_writing.view.position = Vector3(0, 0.40, 0.17)
	_writing.done.connect(func(words_: String) -> void:
		signed_name = words_
		RestStop.of(self).put(&"guest", words_)
		Captions.say(self, "Room 201. The key is on the board."))


func capture() -> Variant:
	return signed_name


func restore(state: Variant) -> void:
	signed_name = String(state)
	_writing.draw()


func _page(typed: String) -> Dictionary:
	var rows: Array = [["Name", "Room", "Staying"]]
	rows.append_array(GUESTS)
	var yours := typed if not typed.is_empty() else signed_name
	rows.append([yours if not yours.is_empty() else "x ____________", "201", "one night" if not yours.is_empty() else ""])
	return {"style": "plain", "size": [0.34, 0.26], "paper": "e9e4d2", "pages": [[
		{"title": "HALFWAY MOTEL  -  Guests", "points": 40}, {"line": true}, {"columns": rows, "points": 34}, {"gap": 2},
		{"small": "Check out is at 11. It has not been 11."}]]}
