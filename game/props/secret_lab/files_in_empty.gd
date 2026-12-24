extends LabFilesInside
## Nothing, checked every few years. Look twice and the card is another one.

var _looks := 0
var _cards: Array[Document] = []


func fill() -> void:
	for i: int in 2:
		var card := paper("empty_%d" % (i + 1), Vector3(0.05 - 0.12 * i, 0.004, 0.12), 0.1 - 0.3 * i)
		_cards.append(card)
	_show()


func opened() -> void:
	_looks += 1
	_show()
	if _looks == 1:
		tell("Nothing. You can tell it is the same nothing.")


func reach(on: bool) -> void:
	super(on)
	_show()


func _show() -> void:
	for i: int in 2:
		var on := i == (1 if _looks > 1 else 0)
		_cards[i].visible = on
		LabFilesKit.allow(_cards[i], on and crate.is_open)


func capture() -> Variant:
	return _looks


func restore(state: Variant) -> void:
	_looks = int(state)
	_show()
