class_name LibBinderyLine
extends Prop
## A string with eight pegs, where the cards the player printed hang until the ninth.

const PEGS := 8

var _places: Array[Node3D] = []


func _ready() -> void:
	for i: int in PEGS:
		var x := (i - (PEGS - 1) / 2.0) * 0.235
		var place := pivot(Vector3(x, -0.03 * (1.0 - x * x), 0.045))
		part(Ironwork.join([[Ironwork.box(Vector3(0.007, 0.05, 0.005), 0.001, "#b08a56 r0.8"), Vector3(-0.0, -0.008, 0.007)], [Ironwork.box(Vector3(0.007, 0.05, 0.005), 0.001, "#a07a48 r0.8"), Vector3(0.0, -0.008, -0.004)]] as Array[Array]), Vector3.ZERO, place)
		_places.append(place)
		handle("", Vector3(0.2, 0.2, 0.05), Vector3(x, -0.09, 0.06), _touch.bind(i)).name = "Peg%d" % i
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(show_cards)
	show_cards()
	set_process(false)


func cards() -> Array:
	return LibBinderyJob.shop(self).get_or_add("cards", [])


func show_cards() -> void:
	var hung := cards()
	for i: int in PEGS:
		for child: Node in _places[i].get_children():
			if child is LibBinderyCard:
				child.queue_free()
		var peg := get_node("Peg%d" % i) as Interactable
		peg.prompt = "Hang a card here"
		if i < hung.size():
			var card := LibBinderyCard.new(hung[i])
			_places[i].add_child(card)
			card.transform = Transform3D(Basis(Vector3.BACK, (((i * 5) % 7) - 3) * 0.012) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.026 - LibBinderyCard.WIDE.y / 2.0, 0.0))
			peg.prompt = "Take down the card"


func _touch(player: Player, i: int) -> void:
	var held := Hands.of(player).item as LibBinderyCard
	var hung := cards()
	if held != null:
		hung.append(held.about)
		while hung.size() > PEGS:
			hung.pop_front()
		Hands.of(player).discard()
	elif i < hung.size():
		Hands.of(player).take(LibBinderyCard.new(hung.pop_at(i)))
	else:
		Captions.say(self, "A peg with nothing on it. The little press can fix that.", 2.5)
		return
	sound("lib_bindery_sort_2", Vector3(0, 0, 0.05), -10.0)
	show_cards()
