extends Prop
## A ledge with a pen on a chain, for writing a card that is in hand.

var _writing: RestStopWriting
var _held: Held


func _ready() -> void:
	tube([Vector3(0.2, 0.98, -0.06), Vector3(0.17, 0.965, 0.0), Vector3(0.15, 0.964, 0.05)], 0.0022, "chrome")
	cylinder(0.005, 0.13, Vector3(0.14, 0.968, 0.09), "#12807e r0.3").rotation = Vector3(PI / 2.0, 0.6, 0)
	_writing = RestStopWriting.new()
	_writing.name = "Writing"
	_writing.prompt = "Write the postcard"
	_writing.longest = 90
	_writing.page = _page
	_writing.position = Vector3(-0.03, 0.965, 0)
	_writing.enabled = false
	add_child(_writing)
	_writing.hide()
	_writing.done.connect(func(words_: String) -> void:
		var card := Hands.carried(self)
		if card != null and card.data.has("words"):
			card.data["words"] = words_
			Captions.say(self, "The mailbox is outside, by the telephone."))
	handle("Write a postcard", Vector3(0.5, 0.12, 0.3), Vector3(0, 1.0, 0), func(player: Player) -> void:
		var card := Hands.carried(self)
		if card == null or not card.data.has("words"):
			Captions.say(self, "It wants a postcard. The rack is right there.")
			return
		_writing.show()
		_writing.enabled = true
		_writing.use(player)
		_writing.enabled = false)
	_writing.finished.connect(_writing.hide)


func _page(typed: String) -> Dictionary:
	return back(typed)


## The back of a card with these words on it.
static func back(words_: String, stamped := "") -> Dictionary:
	var blocks: Array = [{"small": "POST CARD   -   Exit 72, open all night"}, {"line": true}, {"hand": words_ if not words_.is_empty() else " ", "points": 58}]
	if not stamped.is_empty():
		blocks.append_array([{"gap": 6}, {"stamp": stamped, "points": 42, "color": "128a88"}])
	return {"name": "postcard", "style": "letter", "size": [0.24, 0.17], "pages": [blocks]}
